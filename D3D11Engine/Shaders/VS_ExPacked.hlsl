//--------------------------------------------------------------------------------------
// World-mesh vertex shader for the packed 36-byte vertex (ExVertexStructGPU).
// Mirrors VS_Ex.hlsl but decodes the octahedral normal and precomputed tangent from the
// packed stream. See VertexPacking.h (C++) / Shaders/VertexPacking.h (decoders).
//--------------------------------------------------------------------------------------

#include "Globals_VS_ExConstants.h"
#include "VertexPacking.h"
#include "MaterialFx.h"
#include "include/FarField.h"

#ifndef CUSTOM_MATERIAL_SHADER
#define CUSTOM_MATERIAL_SHADER 0
#endif
#if CUSTOM_MATERIAL_SHADER
#ifndef CUSTOM_VERTEX_SHADER_INCLUDE
#define CUSTOM_VERTEX_SHADER_INCLUDE 0
#endif
#if CUSTOM_VERTEX_SHADER_INCLUDE
#include <CUSTOM_PS>
#endif
#ifndef CUSTOM_VS_OUTPUT
#define CUSTOM_VS_OUTPUT \
	float3 vWorldPosition : TEXCOORD6; \
	float3 vNormal : TEXCOORD7; \
	float3 vLocalPosition : TEXCOORD8; \
	float3 vNormalLocal : TEXCOORD9;
#endif
#ifndef CUSTOM_VS
#define CUSTOM_VS \
	Output.vWorldPosition = positionWorld; \
	Output.vNormal = mul(Input.vNormal, (float3x3)M_World); \
	Output.vLocalPosition = Input.vPosition; \
	Output.vNormalLocal = Input.vNormal;
#endif

struct CUSTOM_VS_INPUT
{
	float3 vPosition;
	float3 vNormal;
	float2 vTex1;
	float2 vTex2;
	float4 vDiffuse;
};
#endif

// Static-light far field per wrapped world vertex (bound by D3D11GraphicsEngine::UpdateFarFieldBuffer)
StructuredBuffer<uint> FF_VertexIrradiance : register( t21 );

cbuffer Matrices_PerFrame : register( b0 )
{
	VS_ExConstantBuffer_PerFrame frame;
};

cbuffer Matrices_PerInstances : register( b1 )
{
	VS_ExConstantBuffer_PerInstance cbInstance;
};


//--------------------------------------------------------------------------------------
// Input / Output structures
//--------------------------------------------------------------------------------------
struct VS_INPUT
{
	float3 vPosition	: POSITION;
	float2 vNormalOct	: NORMAL;    // octahedral-encoded (R16G16_SNORM)
	float4 vTangent		: TANGENT;   // R10G10B10A2: xyz + handedness (decoded below)
	float2 vTex1		: TEXCOORD0;
	float2 vTex2		: TEXCOORD1;
	float4 vDiffuse		: DIFFUSE;
	uint vertexId		: SV_VertexID;   // the world mesh is one buffer drawn at base vertex 0
};

// vTangent is appended LAST (before SV_POSITION) so it maps to the trailing interpolator register
// and does not shift the ones PS_Diffuse shares with VS_Ex. PS_Diffuse consumes it; other pixel
// shaders that read only the first registers link fine (VS output is a superset).
struct VS_OUTPUT
{
	float2 vTexcoord		: TEXCOORD0;
	float2 vTexcoord2		: TEXCOORD1;
	float4 vDiffuse			: TEXCOORD2;
	float3 vNormalVS		: TEXCOORD4;
	float3 vViewPosition	: TEXCOORD5;
#if CUSTOM_MATERIAL_SHADER
	float4 vCurrClipPos     : TEXCOORD10;
	float4 vPrevClipPos     : TEXCOORD11;
#else
	float4 vCurrClipPos     : TEXCOORD6;
	float4 vPrevClipPos     : TEXCOORD7;
#endif
	float4 vTangent			: TEXCOORD3;   // view-space tangent (xyz) + handedness (w)
	float4 vPosition		: SV_POSITION;
#if CUSTOM_MATERIAL_SHADER
	CUSTOM_VS_OUTPUT
	float4 vFarField		: TEXCOORD12;
#else
	float4 vFarField		: TEXCOORD8;   // static-light far field, after SV_POSITION so other PSs keep their registers
#endif
};

//--------------------------------------------------------------------------------------
// Vertex Shader
//--------------------------------------------------------------------------------------
VS_OUTPUT VSMain( VS_INPUT PackedInput )
{
	VS_OUTPUT Output;
	#if CUSTOM_MATERIAL_SHADER
	CUSTOM_VS_INPUT Input;
	Input.vPosition = PackedInput.vPosition;
	Input.vNormal = DecodeOctNormal( PackedInput.vNormalOct );
	Input.vTex1 = PackedInput.vTex1;
	Input.vTex2 = PackedInput.vTex2;
	Input.vDiffuse = PackedInput.vDiffuse;
	float4x4 M_World = cbInstance.M_World;
	#endif

	float3 vNormal = DecodeOctNormal( PackedInput.vNormalOct );
	float4 vTangent = DecodeTangent( PackedInput.vTangent );   // xyz = tangent, w = handedness sign

	float3 positionWorld = mul(float4(PackedInput.vPosition,1), cbInstance.M_World).xyz;
	const float3 positionRest = positionWorld;
	positionWorld += MaterialWaveOffset(positionRest, false);

	Output.vPosition = mul( float4(positionWorld,1), frame.M_ViewProj);
	Output.vTexcoord2 = PackedInput.vTex2;
	Output.vTexcoord = PackedInput.vTex1 + TexAniOffset;
	Output.vDiffuse  = PackedInput.vDiffuse;
	Output.vDiffuse.w = PackedInput.vDiffuse.w > 0.0f ? PackedInput.vDiffuse.w : -1.0f;   // alpha 0 = ignoreSunLight (WorldConverter)

	float3x3 worldView = (float3x3)mul(cbInstance.M_World, frame.M_View);
	Output.vNormalVS = mul(vNormal, worldView);
	Output.vTangent = float4( mul(vTangent.xyz, worldView), vTangent.w );
	Output.vViewPosition = mul(float4(positionWorld,1), frame.M_View);

	// Motion Vectors - use UNJITTERED matrices for correct velocity
	Output.vCurrClipPos = mul(float4(positionWorld, 1.0), frame.M_UnjitteredViewProj);
	// Static geometry: only the material waves move it
	Output.vPrevClipPos = mul(float4(positionRest + MaterialWaveOffset(positionRest, true), 1.0), frame.M_PrevViewProj);

	uint ffCount, ffStride;
	FF_VertexIrradiance.GetDimensions( ffCount, ffStride );
	Output.vFarField = ( ffCount > 1 && PackedInput.vertexId < ffCount ) ? float4( FF_DecodeRGB9E5( FF_VertexIrradiance[PackedInput.vertexId] ), 1.0f ) : 0.0f;
	#if CUSTOM_MATERIAL_SHADER
	CUSTOM_VS
	#endif
	return Output;
}
