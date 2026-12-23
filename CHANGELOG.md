# Changelog

Newest first. Each section is also the text of that version's release.

## 1.0.0

The first version with its own repository. The code is the same as the driver in Macadamia 0.3.0 to 0.5.0; only the name shown in apps is new.

- Mesa `fdae82f` (27.0.0-devel)
- `0001`: `VK_KHR_fragment_shader_barycentric`
- `0002`: a second graphics queue with its own KGSL context and a higher priority
- Built with `android-strict=false`, so the extensions Android 13 does not know are not hidden
