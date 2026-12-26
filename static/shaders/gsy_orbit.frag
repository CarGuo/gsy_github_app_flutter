#include <flutter/runtime_effect.glsl>

uniform vec2 center;
uniform float radius;
uniform float longitude;
uniform vec2 sunlight;
uniform float flash;
uniform sampler2D coast;

out vec4 fragColor;

void main() {
    // Inverse orthographic projection. Convert the visible hemisphere to
    // longitude and latitude, rotating the globe about its tilted polar axis.
    vec2 q = (FlutterFragCoord().xy - center) / radius;
    float r2 = dot(q, q);
    vec3 n = vec3(q, sqrt(max(0.0, 1.0 - r2)));
    vec2 axis = mat2(.98163, .19081, -.19081, .98163) * q;
    float y = .97030 * axis.y - .24192 * n.z;
    float z = .24192 * axis.y + .97030 * n.z;
    vec2 uv = vec2(fract(longitude + atan(axis.x, z) * .15915494),
                   .5 + asin(clamp(y, -1.0, 1.0)) * .31830989);
    float land = texture(coast, uv).r;

    // Sun, ambient starlight and a narrow sea reflection move independently
    // of the coastline. The Rive atmosphere continues outside the silhouette.
    vec3 sun = normalize(vec3(sunlight, .58));
    float facing = dot(n, sun);
    float day = smoothstep(-.31, .86, facing);
    vec3 water = mix(vec3(.015, .045, .083), vec3(.175, .416, .505), day);
    vec3 ground = mix(vec3(.028, .092, .120), vec3(.485, .795, .356), day);
    vec3 color = mix(water, ground, land);
    float specular = max(dot(n, normalize(sun + vec3(0,0,1))), 0.0);
    color += vec3(.51, .81, .85) * pow(specular, 38.0) * (.30 - land * .23);
    float fresnel = 1.0 - n.z;
    float rim = fresnel * fresnel * (.26 + .67 * day);
    color += rim * vec3(.26, .76, 1.0);
    color += vec3(.98, .905, .615) * pow(max(0.0, dot(n.xy, sunlight)), 18.0)
             * (.42 + .4 * flash);
    float a = smoothstep(0.0, 2.9 / radius, 1.0 - r2);
    fragColor = vec4(min(color, vec3(1.0)) * a, a);
}
