# Architecture reuse review

- APP-001 Photo Compressor is on another computer and was unavailable in this session. The founder previously authorized APP-002 as reference.
- APP-002 Work Hours Tracker, commit `4288c869a01d48fa695c1877fa7e4699e180d01c`: Flutter/Android shell, local SQLite, Riverpod and GoRouter boundaries were inspected. APP-002 reports unverified production billing and ads and incomplete independent/physical QA; none are represented as verified here.
- APP-003 Video Compressor, commit `08daf887352560ae8c35982ed17d0a8c7169d10d`: theme conversion and prototype patterns inspected; premium verification is not deployed or tested.
- Shared Theme A is sourced from `englishbd` design tokens (`packages/design-tokens/src/tokens.css`, blob 8511b25667018271c21526b1767c9d38047b9a95). The prototype uses its previously checked sRGB background, foreground and teal; concept B adds the learner palette blue.
- This stage is a separate preview-only Flutter app with fictional in-memory data, not the functional architecture. No account, ad unit, signing or billing credentials were copied. Existing products are untouched. Production implementation and reuse of tested service boundaries must follow design approval.
