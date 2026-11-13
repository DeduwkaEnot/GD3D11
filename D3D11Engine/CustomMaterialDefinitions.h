#pragma once

#include <string>
#include <string_view>
#include <vector>

struct CustomMaterialDefinition {
    std::string name;
    std::string vertexShader;
    std::string pixelShader;
    std::vector<float> pixelShaderParameters;
    std::vector<std::string> textures;
};

/** Parses the relaxed CustomMaterials.json format used by existing Gothic mods. */
bool LoadCustomMaterialDefinitions( const std::string& path,
    std::vector<CustomMaterialDefinition>& definitions, std::string& error );

/** Material names in ZenGin are case-insensitive ASCII identifiers. */
std::string NormalizeCustomMaterialName( std::string_view name );
