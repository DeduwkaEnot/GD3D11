//--------------------------------------------------------------------------------------
// World/VOB-Pixelshader for G2D3D11 by Degenerated
//--------------------------------------------------------------------------------------

#include <TransparencyFog.h>

#ifndef CUSTOM_MATERIAL_SHADER
#define CUSTOM_MATERIAL_SHADER 0
#endif
#if CUSTOM_MATERIAL_SHADER
#include <CUSTOM_PS>
#endif

//--------------------------------------------------------------------------------------
// Textures and Samplers
//--------------------------------------------------------------------------------------
SamplerState SS_Linear : register( s0 );
Texture2D	TX_Texture0 : register( t0 );

struct FFData {
	float4 textureFactor;
};

cbuffer cbFFData : register( b0 ) {
	FFData cbFFData;
};

//--------------------------------------------------------------------------------------
// Input / Output structures
//--------------------------------------------------------------------------------------
struct PS_INPUT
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
	float4 vTangent			: TEXCOORD3;  // present so the signature matches the VS_Ex family (unused here)
	float4 vPosition		: SV_POSITION;
#if CUSTOM_MATERIAL_SHADER
	#ifdef CUSTOM_PS_INPUT
	CUSTOM_PS_INPUT
	#endif
#endif
};


//--------------------------------------------------------------------------------------
// Pixel Shader
//--------------------------------------------------------------------------------------
float4 PSMain( PS_INPUT Input ) : SV_TARGET
{
	float4 color = TX_Texture0.Sample(SS_Linear, Input.vTexcoord);
	// Instanced VOBs flag focus as w = 2.0; clamp so it can't leak into the blend alpha.
	color *= float4(Input.vDiffuse.rgb, saturate(Input.vDiffuse.w));
#ifdef USE_FFDATA
	color *= cbFFData.textureFactor;
#endif
	#ifdef CUSTOM_COLOR
	CUSTOM_COLOR
	#endif
	//return float4(1,0,0,1);
	
	return float4(ApplyTransparencyFog(color.rgb, Input.vViewPosition), color.a);
}

