# Third-party attribution

## NetSpeed — jodacame

- Repository: https://github.com/jodacame/NetSpeed
- Author: **jodacame**
- License: **MIT**, copyright © 2026 jodacame
- Source revision: `fc15e8e01eeaa0f3649d1bd07d222d0563a6274f`
- Original license: [third-party/NetSpeed-LICENSE.txt](third-party/NetSpeed-LICENSE.txt)

JIAYU NetSpeed adapts the upstream network interface counter traversal (`getifaddrs`, `AF_LINK`, `if_data`). This is actual code reuse, not only visual inspiration. The traversal was changed to keep per-interface samples, skip missing addresses, use measured elapsed time, avoid adding VPN tunnel traffic to physical interface totals, and handle new/reset interfaces and long sampling gaps.

The settings menu, byte/bit units, compact rendered status item, font selection, login-item setting, branding and packaging were implemented for JIAYU NetSpeed. The upstream per-process `nettop` monitoring and popover UI are not included.

This is an independently maintained derivative, not an official release from or endorsement by jodacame.

## Assets and fonts

The app icon was generated with OpenAI ImageGen for this project. Public releases do not redistribute the proprietary local font files used in the personal package. System fonts are used by default; users can select fonts installed on their Mac.

The personal font-bundled edition is restricted to non-commercial use of its embedded fonts. Font copyright remains with the original rights holders; the applicable font license governs actual use. The project's MIT source-code license does not license those fonts. They are not included in this public repository or its release assets.
