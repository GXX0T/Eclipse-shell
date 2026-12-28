#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float feather;
    float aspectRatio;
    vec2 center;
    vec2 size1;
    vec2 size2;
};

layout(binding = 1) uniform sampler2D source1;
layout(binding = 2) uniform sampler2D source2;

vec2 coverUv(vec2 uv, vec2 imgSize, float screenAspect) {
    if (imgSize.x <= 0.0 || imgSize.y <= 0.0) return uv;
    float imgAspect = imgSize.x / imgSize.y;
    vec2 scale = vec2(1.0);
    if (imgAspect > screenAspect) {
        scale.x = screenAspect / imgAspect;
    } else {
        scale.y = imgAspect / screenAspect;
    }
    return (uv - 0.5) * scale + 0.5;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 diff = uv - center;
    diff.x *= aspectRatio;

    float maxDist = length(vec2(max(center.x, 1.0 - center.x) * aspectRatio, max(center.y, 1.0 - center.y)));
    float dist = length(diff) / maxDist;

    float mask = 1.0 - smoothstep(progress - feather, progress + feather, dist);

    vec4 col1 = texture(source1, coverUv(uv, size1, aspectRatio));
    vec4 col2 = texture(source2, coverUv(uv, size2, aspectRatio));

    fragColor = mix(col1, col2, mask) * qt_Opacity;
}
