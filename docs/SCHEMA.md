# Configuration schema

MacroPad stores a versioned, local JSON document at `data/config.json`. Export uses the same schema. The top-level fields are `schemaVersion`, `activeProfileId`, `profiles`, `macros`, `variables`, and `appSettings`.

`Profile` has `id`, `name`, `icon`, `buttons`, and optional `settings`. Every profile has exactly nine `Button` records. A button has `id`, `label`, `icon`, `actionType`, `actionConfiguration`, `variables`, `enabled`, `requiresConfirmation`, and `tooltip`.

`actionConfiguration.target` is the target or command. `actionConfiguration.arguments` is optional for application actions. Supported action types are `application`, `website`, `file`, `folder`, `shell`, and `macro`.

`Macro` has `id`, `name`, and ordered `steps`. A step is either `action` (action type/configuration) or `delay` (`delayMilliseconds`, 0 to 3,600,000).

`variables` is an array of `{ "name": "PROJECT_DIR", "value": "C:\\Projects\\Robot" }`. References use `${PROJECT_DIR}`.

## Marketplace compatibility

UUID IDs, explicit schema versioning, structured actions, and portable relative image references are deliberate integration points. A future marketplace can validate this JSON, attach metadata/signatures, and package the referenced `images/` assets. JSON import/export currently transfers configuration only; image assets must be copied alongside the receiving local `data/images` directory if they are custom.
