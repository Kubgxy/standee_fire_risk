---
description: Create stunning, zero-dependency HTML presentations from scratch, notes, or by converting PowerPoint files.
---

# /frontend-slides - HTML Slideshow Creator

$ARGUMENTS

---

## Task

This command starts a new browser-native HTML presentation creation, conversion, or modification process.

### Steps:

1. **Detect Mode**
   - **Mode A: New Presentation** (From scratch/notes)
   - **Mode B: PPT Conversion** (Convert .pptx file)
   - **Mode C: Enhancement** (Modify existing slides)

2. **Discovery & Setup**
   - Ask user for:
     - **Purpose** (Pitch deck / Tutorial / Talk / Internal)
     - **Length** (Short 5-10 / Medium 10-20 / Long 20+)
     - **Content** (Provided text, rough notes, or topic only)
     - **Density** (Low density speaker-led vs High density reading-first)
   - For Thai presentations, recommend professional Google Fonts (e.g., **IBM Plex Sans Thai** for corporate, **Kanit/Prompt** for modern/youthful).

3. **Style Discovery & Previews**
   - Generate **3 single-slide title previews** under `.frontend-slides/slide-previews/` using templates from `bold-template-pack` and presets from `STYLE_PRESETS.md`.
   - Show them to the user and ask which style they prefer.

4. **Generation & Verification**
   - Expand the chosen style into a full self-contained HTML slideshow using the fixed 16:9 stage rules.
   - Verify layout and font rendering (especially Thai characters if applicable).

5. **Delivery, Deployment & Export**
   - Save presentation file.
   - Offer Vercel deployment via `scripts\deploy.bat` and PDF export via `scripts\export-pdf.bat`.

---

## Usage Examples

```
/frontend-slides Create a pitch deck for a new solar energy project at MEA
/frontend-slides Convert slide_deck.pptx to a modern HTML presentation
/frontend-slides Enhance my existing presentation.html by adding animations to the third slide
```

---

## Before Starting

Always remind the user to have their text content or PPTX file path ready. Make sure they understand that the output will be a single, zero-dependency HTML file that runs entirely in the browser.
