# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.1] - 2026-12-30

## [1.2.0] - 2026-12-30
### Added
- [#63] [#33] A Preview button on each configuration shows who would be sent to collections, and who already in collections would be cleared, if it ran today, without changing patrons or sending anything. The lists can be exported. Works before the plugin or configuration is enabled, and needs permission to view patrons (list_borrowers) This preview also allows to export the results, which could be used to mark existing patrons in collections during an add-on migration to an existing server.

### Fixed
- [#61] Exemption flag tooltip is incorrect
- [#62] Cannot skip providing an exemption
- The configuration page did not work on Koha 26.11: no configurations were listed, and the patron category and debit type dropdowns and saving were broken, because Koha now refuses the outdated bDestroy table option (Koha bug 38185)

### Removed
- Unused `POST /config/{config_id}/enable` API route, which always failed with a 500 because it had no controller method

## [1.1.4] - 2026-12-09

### Fixed
- [#60] Loading the plugin (e.g. when the REST API starts, or when Koha installs or upgrades plugins) no longer replaces Koha's database connection, which lost the transaction in progress and made the new connection wait on its locks, and broke other plugins' tests just by having this plugin installed; the plugin's tables are registered in the connection in use instead

## [1.1.3] - 2026-11-12

## [1.1.2] - 2026-10-16

### Added
- An "Import settings" button on the Plugin settings tab copies the old Gentle Nudge plugin's (UniqueCollections) settings into the global configuration, for installations that already had this plugin before 1.1.0 and so never ran the migration on install. Shown only when the old plugin has saved settings; importing again updates the "UMS Gentle Nudge" SFTP server rather than adding another

## [1.1.1] - 2026-10-16

### Fixed
- Reinstalling the plugin over an existing installation (for example after its plugin_data was lost) no longer turns the plugin off, resets the fine branch setting, adds a second global configuration, or overwrites the global configuration with the old Gentle Nudge plugin's settings

## [1.1.0] - 2026-10-16

### Added
- Installing the plugin copies the settings of the single-configuration Gentle Nudge plugin (UniqueCollections) into the global configuration, including its SFTP settings as a new SFTP server. Values that cannot be carried over are written to the action log. The plugin is left disabled until it is turned on

### Changed
- With "Clear flag when balance at or below threshold" (clear_below) set to No, patrons are no longer cleared from collections when they pay in full; they are never cleared automatically, as with the old Gentle Nudge plugin's auto clear setting

### Fixed
- Configurations scheduled for Sunday never ran new submissions, and were sent update reports on Sundays instead

## [1.0.0] - 2026-10-16

### Added
- Configuration values are checked when a configuration is saved (numbers, day of week, fee age window, flags, date, email addresses, debit types, patron categories, servers, and that an enabled configuration has an SFTP server or UMS email address); the form shows what needs fixing

### Removed
- The plugin's reports tool page, which failed whenever a search was run and could have exported the whole Koha action log; it will be rebuilt
- Unused umshome.tt template

### Changed
- The update report now clears patrons from collections according to "Clear flag when balance at or below threshold" (clear_below): when on, at or below the clear threshold; when off, only once paid in full. "Remove restriction" now only controls whether the collections restriction is lifted, rather than whether patrons are cleared at all
- New submissions are now sent to collections in a single transaction: if the report cannot be delivered to UMS (by SFTP or the UMS email address), patron flags, restrictions and processing fees are rolled back so the patrons are picked up again on the next run. A configuration with neither an SFTP server nor a UMS email address no longer flags anyone
- Report delivery failures (SFTP, UMS email, additional email) are all attempted and reported together instead of stopping at the first failure
- Each configuration in the nightly cron now runs in its own try/catch, so one failing configuration no longer stops the others; all errors are reported together at the end of the run
- The nightly cron now exits early when the plugin is not enabled, instead of erroring on every configuration

### Fixed
- A second global configuration could be created, and editing a configuration could move it onto a library or group that already had one; duplicates are now refused when adding and editing, and the database enforces one configuration per library and per group
- Errors when saving a configuration were not shown in the form (except duplicates)
- The configs API controller did not load Try::Tiny, so its error handling never ran and errors became generic 500 responses
- Configuration values (patron category codes, attribute codes, day ranges, thresholds, dates, library and group) are now passed to the report queries as bound values instead of being pasted into the SQL; a category code containing a quote previously broke the query
- An unknown "Fines should use the branch of" setting now fails with a clear error instead of producing invalid SQL
- Editing a configuration did not load its "Remove minors" setting, so saving could silently turn it on
- The SMTP server selector listed no servers and its choice was never saved, so reports were always emailed through the default SMTP server
- Editing a configuration without an SFTP server, or creating a new one, kept the SFTP server of the previously opened configuration, which saving then stored
- Values on the configuration page (library, group, category, debit type, attribute and server names and codes, email addresses) are now HTML-escaped
- Balances of 1,000,000 or more were compared against the clear threshold incorrectly
- Exemptions stored in sort1/sort2 were ignored, so exempt patrons were sent to collections
- New submissions query failed with "Column 'attribute' in WHERE is ambiguous" when both the collections and exemption flags were patron attributes
- "Require lost fee" setting had no effect; patrons are now only sent to collections when it is on if they have an outstanding lost fee
- Total_Plus_Fee in the new submissions report did not include the processing fee; the fee was passed to FORMAT() as the number of decimal places
- SFTP upload never ran because the reports looked up the wrong parameter, and a failed upload was ignored
- "Item home branch" fine branch setting produced invalid SQL, so reports failed for library and group configurations
- Archived report CSVs older than 30 days were never deleted because the clean up looked for the wrong file names; update-only configurations' archives are now cleaned up too
- Restriction and remove-restriction settings were compared against 'yes' but stored as 1/0, so restrictions were never added and patrons were never cleared from collections
- Clearing a patron from collections now sets a sort1/sort2 flag to '0' (matching the '1' used when flagging) instead of 'no'
- Missing patron in clear_patron_from_collections no longer exits the caller's loop via `next`
- New submissions report was emailed to each recipient twice (once per recipient), and its error handler was detached from its `try`, so failures such as an unsent email were silently ignored

## [0.9.24] - 2026-09-18

## [0.9.23] - 2026-09-08

### Fixed
- Fixed incorrectly formatted headers in csv for sync

## [0.9.22] - 2026-09-08

### Fixed
- Fixed issue with sending incomplete file instead of the csv with patron information

## [0.9.21] - 2026-08-31

## [0.9.20] - 2026-08-31

## [0.9.19] - 2026-08-31

## [0.9.18] - 2026-08-31

## [0.9.17] - 2026-08-28

### Fixed
- Updated DEVELOPMENT.md to reflect correct file structure
- Fix file naming based on action
- Removed warns

### Added
- Added sub not_today_enabled_configs for the updates report
- Used not_today_enabled_configs to simplify update process
- [#16] Add/update logging for report creation


## [0.9.16] - 2026-08-28

### Fixed
- Sync/Update subroutine not creating CSV

## [0.9.15] - 2026-08-24

### Fixed
- Change structure of sync subroutine

## [0.9.14] - 2026-08-24

### Fixed
- Fixed build_params to properly return the params

## [0.9.13] - 2026-08-24

### Fixed 
- Sync button usage
- Attribute structure in report

## [0.9.11] - 2026-08-12

## [0.9.10] - 2026-08-12

## [0.9.9] - 2026-08-12

### Fixed
- Updated schema

## [0.9.8] - 2026-08-12

## [0.9.7] - 2026-08-11

## Added
- Make uninstall drop the tables

## [0.9.6] - 2026-08-11

### Fixed
- Additional mismatch with sftp and sftp_server fixes

## [0.9.5] - 2026-08-11

### Added
- CI improvements 
- Changelog automation

## [0.9.1] - 2026-08-11

### Fixed
- Column name mismatch between table and API

## [0.9.0] - 2026-06-29

### Fixed
- Defaults now save correctly on install
- Updated branch selector to accruately reflect accountlines is what it chcks
- Remove dated warns
- Remove dated console logs

## [0.8.0] - 2026-06-29

### Fixed
- Added SFTP server capabilities
- Cleaned up SMTP server section

## [0.7.2] - 2026-06-16

### Fixed
- `today_enabled_configs` now returns a proper `UMS::GentleNudge::Configs` resultset instead of a broken hashref
- Fixed filtering: method now filters on both `enabled` and `day_of_week` (previously used non-existent `run_on_dow` column)
- Callers use `$self->configs->today_enabled_configs` factory method instead of direct class calls
- Fixed fat comma (`=>`) used instead of assignment (`=`) in cronjob caller
- Fixed `foreach` on scalar replaced with proper `->next` iteration
- Replaced hashref field access (`$config->{field}`) with object accessors (`$config->field`)
- Removed stale `warn` statements from production code

### Added
- Unit tests for `today_enabled_configs` with deterministic date mocking

## [0.7.1] - 2026-06-08

### Fixed
- CI: Add `permissions` block to workflow to fix publish-test-results 403 after repo transfer (#21)
- CI: Add missing `devDependencies` (gulp, vinyl) for kpz build step (#21)

## [0.7.0] - 2026-06-08

### Fixed
- Schema Result column mismatch: renamed `debit_type` to `config_debit_type` to match actual DB column (#22)
- Removed duplicate `require_lost` column declaration in Schema Result
- CI test failures caused by Unknown column 'debit_type' in INSERT

### Changed
- Normalized `debit_types` and `patron_categories` from JSON VARCHAR columns into proper join tables (#23)
- API input now uses `debit_type_codes` and `patron_category_codes` (arrays of strings)
- API output embeds full `Koha::Account::DebitTypes` and `Koha::Patron::Categories` objects via `x-koha-embed`
- ConfigController uses `set_debit_types`/`set_patron_categories` methods instead of raw DBIC calls
- OpenAPI spec: `x-koha-embed` defined as proper header parameter with enum
- JS updated to use new field names and embed header on edit form load

### Added
- Join tables `config_dt` and `config_pc` with real FKs to `account_debit_types` and `categories`
- Schema Result classes for link tables with `belongs_to` relationships
- `debit_types()`, `patron_categories()`, `set_debit_types()`, `set_patron_categories()`, `add_debit_type()`, `add_patron_category()` methods on `UMS::GentleNudge::Config`
- Schema source registration in plugin BEGIN block for Plack compatibility
- Legacy field name support (`debit_type`, `patron_categories`) for backward compatibility
- Project badges in README (#26)
