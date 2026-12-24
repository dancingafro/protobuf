-- protobuf C++ runtime (full libprotobuf: the GameNetworkingSockets .proto files are optimize_for = SPEED)
-- with utf8_range, as one static library. Source lists come from upstream's src/file_lists.cmake.
-- Include abseil-cpp's premake5.lua first.
--
-- protoc is only needed to regenerate Afro/src/Platform/Gns/Generated after a protobuf or GNS update, so it is
-- not part of the normal workspace: call AfroProtocProject() in a tool workspace (see GameNetworkingSockets/premake5.lua).

local root = _SCRIPT_DIR

ProtobufIncludeDirs = { root .. "/src", root .. "/third_party/utf8_range" }

local function FileList(name)
    local text = io.readfile(root .. "/src/file_lists.cmake")
    local block = text:match("\nset%(" .. name .. "%s(.-)\n%)")
    if block == nil then
        error("protobuf: src/file_lists.cmake has no list " .. name)
    end
    local files = {}
    for file in block:gmatch("%${protobuf_SOURCE_DIR}/(%S+)") do
        table.insert(files, root .. "/" .. file)
    end
    return files
end

local function ProtobufProjectSettings()
    location("%{wks.location}/bin-int/projects/%{prj.name}")
    language "C++"
    cppdialect "C++20"
    staticruntime "on"
    warnings "Off"
    disablewarnings { "4244", "4267" } -- code generation warnings that warnings "Off" does not cover
    AfroProtobufToolset()

    targetdir("%{wks.location}/bin/" .. outputdir .. "/%{prj.name}")
    objdir("%{wks.location}/bin-int/" .. outputdir .. "/%{prj.name}")

    includedirs(ProtobufIncludeDirs)
    includedirs { AbseilIncludeDir }
    defines { "NOMINMAX", "_CRT_SECURE_NO_WARNINGS", "GOOGLE_PROTOBUF_CMAKE_BUILD" }
    buildoptions { "/utf-8", "/bigobj" }

    filter "system:windows"
        systemversion "latest"

    filter "configurations:Debug"
        runtime "Debug"
        symbols "on"

    filter "configurations:Release or configurations:Dist"
        runtime "Release"
        optimize "speed"
        symbols "on"
        defines { "NDEBUG" }
    filter {}
end

project "protobuf"
    ProtobufProjectSettings()
    kind "StaticLib"

    files(FileList("libprotobuf_srcs"))
    files { root .. "/third_party/utf8_range/utf8_range.c" }

function AfroProtocProject()
    project "protoc"
        ProtobufProjectSettings()
        kind "ConsoleApp"

        files(FileList("libprotoc_srcs"))
        files(FileList("libupb_srcs"))
        files
        {
            root .. "/upb/reflection/cmake/google/protobuf/descriptor.upb_minitable.c",
            root .. "/upb/reflection/cmake/google/protobuf/json_enumvalue_options.upb_minitable.c",
            root .. "/src/google/protobuf/compiler/main.cc",
        }
        includedirs { root, root .. "/upb/reflection/cmake" }
        links { "protobuf", "abseil" }
        cdialect "C11" -- upb
end
