# Additive migration map — review before moving anything

This ICM is built as a new workspace, not a destructive restructure. Existing public source paths remain stable. Known consumers: app starter copies app-design; design documents link to one another; website templates use shared Astro components; the corporate site uses its own static deployment and instructions. External consumer paths are unknown and must be confirmed before any later move.

| Existing home | Role | Target |
|---|---|---|
| app-design/README.md | catalog | retained; referenced by shared router |
| app-design/*.md and templates/ | stable factory/contracts | retained; linked, never duplicated |
| app-starter/ | factory/generator | retained; linked |
| websites/templates/ | factory | retained; linked |
| Existing corporate website | production product | untouched |
| Commercial Notion/Drive | factory sources | retained private; fill SOURCE_MAP only in private copy |
| New private concept records | per-run products | instantiate from _templates/concept |

No existing files are moved, deleted, archived or copied into public work products. Before proposing any future move, inventory all files, check all referrers and case-folded collisions, request owner's approval, copy and hash-verify before removal; test actual downstream consumers. No publish/merge follows automatically.

Method references: [ICM skill](https://github.com/RinDig/icm-architect/blob/main/SKILL.md) and [ICM core](https://github.com/RinDig/icm-architect/blob/main/references/core.md).
