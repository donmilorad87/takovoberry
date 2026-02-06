# UI Settings and Email Reports

## Language and theme

### Flutter app
- Language picker uses flags only (no text) to avoid overlap. The selection is saved locally and reused on next launch.
- API requests include the language in `Accept-Language` and `Language` headers so the backend can localize PDF labels.
- Theme switch is light/dark only (no system option).

### WordPress plugin (Blueberry → Configurations)
- Language is selected by flag buttons in the header. The choice is stored in the `blueberry_language` cookie and applies after page reload.
- Theme switch toggles light/dark. The `blueberry_theme` cookie stores the choice. When the cookie is missing, the UI follows the system preference.

## Email reports

### Where to trigger
Email reports are sent from the Flutter app (Visits, Infrastructure, Analyses, Timeline screens) and use the API endpoints documented in `docs/api.md`.

### Requirements
- SMTP settings must be configured in WordPress admin (Blueberry → Configurations).
- The `to` address is required; other fields are optional.

### What is sent
- A PDF report is generated and attached to the email.
- Visits report:
  - Rows are stacked (Date → Phenophase → Todos → Note → Image).
  - Todo images are thumbnails (max 160px on the longer side) with a link to the full image.
  - The main visit image spans the full PDF width and links to the original file.
- Infrastructure report:
  - Each item image is max 160px on the longer side.
- Analyses report:
  - The table includes a link to each attached analysis PDF.
  - The linked PDF pages are appended after the table.
- Timeline report:
  - Combines visits and analyses in a single PDF.

### Notes
- Very large images can increase the attachment size and may be rejected by the SMTP provider.
- If email sending fails, check WordPress debug logs for `[Blueberry Email]` and `[Blueberry PDF]` entries.
