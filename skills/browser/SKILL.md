---
name: browser
description: Web browser automation via Playwright MCP -- clicking elements, filling forms, taking screenshots, evaluating JavaScript, scraping pages, testing web apps, navigating sites, handling dialogs, uploading files, and saving PDFs. NOTE: This skill documents usage patterns for the Playwright MCP which stays as a live running MCP server. It does NOT replace the MCP.
converted_from: https://github.com/microsoft/playwright-mcp
local_dependencies: playwright-mcp (running MCP server)
offline: false
---

# Browser Automation (Playwright MCP)

## Overview

This skill is **different from all other skills** in the OfflineMPCs system. Playwright MCP stays as a **live MCP server** because browser state requires a persistent running process -- DOM state, cookies, sessions, open tabs, and JavaScript context cannot be captured in static tool definitions. This SKILL.md documents **usage patterns, common workflows, and best practices**. It does NOT replace the MCP server.

**Why it stays as a live MCP:**
- Browser state is inherently stateful (page DOM, cookies, sessions, local storage)
- Tools return real-time snapshots of live pages that change between calls
- Accessibility refs (`ref` parameters) are generated dynamically per page load
- Multi-tab and navigation history require a persistent browser process

**What this document provides:**
- Complete reference for all 26 tools with parameters and usage guidance
- 5 common workflow patterns with step-by-step tool sequences
- Troubleshooting for frequent issues
- Install and startup instructions

**Classification:** 25 tools are LOCAL (operate on browser state already in memory), 1 tool (`browser_navigate`) is NETWORK-REQUIRED (fetches remote URLs).

---

## Dependencies

### Install Playwright MCP Server

```bash
# Install globally via npm
npm install -g @anthropic/playwright-mcp

# Or install locally in a project
npm install @anthropic/playwright-mcp
```

### Install Playwright Browsers

```bash
# Install Chromium (default browser used by Playwright MCP)
npx playwright install chromium

# Or use the MCP tool itself after server starts
# -> browser_install
```

### Start the MCP Server

**Claude Desktop / claude_desktop_config.json:**
```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["@anthropic/playwright-mcp"]
    }
  }
}
```

**With capability flags (for vision/PDF features):**
```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["@anthropic/playwright-mcp", "--caps", "core,tabs,pdf,vision"]
    }
  }
}
```

**Capability flags:**
- `core` -- default navigation, clicking, typing, snapshots
- `tabs` -- multi-tab management
- `pdf` -- save pages as PDF
- `vision` -- coordinate-based mouse operations (requires screenshot-capable model)

---

## Operations Reference

### Navigation (2 tools)

#### `browser_navigate`
**Classification:** NETWORK-REQUIRED
Navigate to a URL in the browser. This is the only tool that requires network access.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `url` | string | yes | Full URL to navigate to |

**Returns:** Page title and current URL after navigation completes.

```
browser_navigate(url: "https://example.com")
browser_navigate(url: "https://github.com/microsoft/playwright")
browser_navigate(url: "file:///Users/me/project/index.html")  # local files work too
```

#### `browser_navigate_back`
**Classification:** LOCAL
Navigate back in browser history (equivalent to clicking the back button).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Page title and URL after navigating back.

```
browser_navigate_back()
```

---

### Interaction (8 tools)

#### `browser_click`
**Classification:** LOCAL
Click an element on the page. Uses accessibility tree refs from a prior snapshot.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `element` | string | yes | Human-readable description of the element |
| `ref` | string | yes | Accessibility ref from page snapshot |

**Returns:** Page snapshot after the click.

```
browser_click(element: "Login button", ref: "e12")
browser_click(element: "Submit form", ref: "e45")
```

**Note:** Always call `browser_snapshot` first to obtain valid `ref` values. Refs change on every page load or navigation.

#### `browser_hover`
**Classification:** LOCAL
Hover over an element to trigger hover states, tooltips, or dropdown menus.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `element` | string | yes | Human-readable description |
| `ref` | string | yes | Accessibility ref from snapshot |

**Returns:** Page snapshot after hover.

```
browser_hover(element: "User menu dropdown", ref: "e8")
```

#### `browser_drag`
**Classification:** LOCAL
Drag an element from one location to another (e.g., sortable lists, kanban boards).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `startElement` | string | yes | Description of element to drag |
| `startRef` | string | yes | Ref of the source element |
| `endElement` | string | yes | Description of the drop target |
| `endRef` | string | yes | Ref of the target element |

**Returns:** Page snapshot after drag completes.

```
browser_drag(startElement: "Task card", startRef: "e20", endElement: "Done column", endRef: "e35")
```

#### `browser_type`
**Classification:** LOCAL
Type text into an editable element (input, textarea, contenteditable).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `element` | string | yes | Description of the input field |
| `ref` | string | yes | Accessibility ref |
| `text` | string | yes | Text to type |
| `submit` | boolean | no | If true, press Enter after typing |

**Returns:** Page snapshot after typing.

```
browser_type(element: "Search box", ref: "e5", text: "playwright MCP")
browser_type(element: "Username field", ref: "e10", text: "admin", submit: false)
browser_type(element: "Search input", ref: "e3", text: "query", submit: true)
```

#### `browser_select_option`
**Classification:** LOCAL
Select one or more options in a `<select>` dropdown.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `element` | string | yes | Description of the dropdown |
| `ref` | string | yes | Accessibility ref |
| `values` | string[] | yes | Array of option values to select |

**Returns:** Page snapshot after selection.

```
browser_select_option(element: "Country dropdown", ref: "e15", values: ["US"])
browser_select_option(element: "Tags multi-select", ref: "e22", values: ["bug", "urgent"])
```

#### `browser_fill_form`
**Classification:** LOCAL
Fill out an entire form at once with multiple field values.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `formData` | array | yes | Array of `{ref, value}` objects |
| `submit` | boolean | no | If true, submit the form after filling |

**Returns:** Page snapshot after form fill.

```
browser_fill_form(
  formData: [
    {"ref": "e10", "value": "John Doe"},
    {"ref": "e11", "value": "john@example.com"},
    {"ref": "e12", "value": "securePass123"}
  ],
  submit: true
)
```

#### `browser_press_key`
**Classification:** LOCAL
Press a keyboard key or key combination (e.g., Enter, Escape, keyboard shortcuts).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `key` | string | yes | Key name (e.g., "Enter", "Escape", "Control+a") |

**Returns:** Page snapshot after key press.

```
browser_press_key(key: "Enter")
browser_press_key(key: "Escape")
browser_press_key(key: "Control+a")
browser_press_key(key: "Tab")
```

#### `browser_file_upload`
**Classification:** LOCAL
Upload one or more files to a file input element.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `paths` | string[] | yes | Absolute paths to files to upload |
| `ref` | string | yes | Ref of the file input element |

**Returns:** Page snapshot after upload.

```
browser_file_upload(paths: ["/Users/me/photo.png"], ref: "e30")
browser_file_upload(paths: ["/tmp/doc1.pdf", "/tmp/doc2.pdf"], ref: "e30")
```

---

### Inspection (5 tools)

#### `browser_snapshot`
**Classification:** LOCAL
Take an accessibility snapshot of the current page. This is the **primary tool for reading page content** and obtaining element refs for interaction.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Full accessibility tree of the page with element refs.

```
browser_snapshot()
```

**Critical:** Call this before any `browser_click`, `browser_type`, `browser_hover`, or other ref-based operations. The refs are only valid for the current page state.

#### `browser_take_screenshot`
**Classification:** LOCAL
Capture a visual screenshot of the current page as a PNG image.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `raw` | boolean | no | If true, return raw PNG bytes instead of base64 |

**Returns:** Screenshot image (PNG).

```
browser_take_screenshot()
browser_take_screenshot(raw: true)
```

#### `browser_console_messages`
**Classification:** LOCAL
Retrieve all console messages (log, warn, error, info) from the browser console.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Console message log with types and content.

```
browser_console_messages()
```

#### `browser_network_requests`
**Classification:** LOCAL
Get a log of network requests made by the page (XHR, fetch, resources).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Network request log with URLs, methods, and status codes.

```
browser_network_requests()
```

#### `browser_evaluate`
**Classification:** LOCAL
Execute arbitrary JavaScript in the browser console and return the result.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `expression` | string | yes | JavaScript expression to evaluate |

**Returns:** Evaluation result (stringified).

```
browser_evaluate(expression: "document.title")
browser_evaluate(expression: "document.querySelectorAll('a').length")
browser_evaluate(expression: "JSON.stringify(localStorage)")
browser_evaluate(expression: "window.innerWidth + 'x' + window.innerHeight")
```

---

### Code Execution (1 tool)

#### `browser_run_code`
**Classification:** LOCAL
Run a Playwright code snippet directly in the browser context. More powerful than `browser_evaluate` -- can use full Playwright APIs.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `code` | string | yes | Playwright JavaScript code to execute |

**Returns:** Execution result.

```
browser_run_code(code: "await page.waitForSelector('.loaded')")
browser_run_code(code: "const rows = await page.$$('table tr'); return rows.length;")
```

---

### Dialog Handling (1 tool)

#### `browser_handle_dialog`
**Classification:** LOCAL
Accept or dismiss a browser dialog (alert, confirm, prompt).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `accept` | boolean | yes | True to accept, false to dismiss |
| `promptText` | string | no | Text to enter in a prompt dialog |

**Returns:** Confirmation that dialog was handled.

```
browser_handle_dialog(accept: true)
browser_handle_dialog(accept: false)
browser_handle_dialog(accept: true, promptText: "user input value")
```

**Note:** Call this when a dialog appears. If you anticipate a dialog (e.g., a delete confirmation), be ready to call this immediately after the triggering action.

---

### Wait / Synchronization (1 tool)

#### `browser_wait_for`
**Classification:** LOCAL
Wait for a condition before proceeding -- time delay, navigation event, or text appearance.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `time` | number | no | Milliseconds to wait |
| `event` | string | no | Event to wait for (e.g., "load", "domcontentloaded") |
| `text` | string | no | Text to wait for on the page |

**Returns:** Page snapshot after the wait condition is met.

```
browser_wait_for(time: 2000)
browser_wait_for(text: "Results loaded")
browser_wait_for(event: "load")
```

**Tip:** Use `text` waits over `time` waits whenever possible -- they are more reliable and faster.

---

### Tab Management (2 tools)

#### `browser_tabs`
**Classification:** LOCAL
List all currently open browser tabs with their titles and URLs.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** List of tab titles and URLs.

```
browser_tabs()
```

#### `browser_close`
**Classification:** LOCAL
Close the current browser tab.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Confirmation that the tab was closed.

```
browser_close()
```

---

### Window / Display (1 tool)

#### `browser_resize`
**Classification:** LOCAL
Resize the browser viewport to specific dimensions (useful for responsive testing).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `width` | number | yes | Viewport width in pixels |
| `height` | number | yes | Viewport height in pixels |

**Returns:** Confirmation of new dimensions.

```
browser_resize(width: 1920, height: 1080)   # Desktop
browser_resize(width: 375, height: 812)      # iPhone X
browser_resize(width: 768, height: 1024)     # iPad
browser_resize(width: 1440, height: 900)     # Laptop
```

---

### Output / Export (1 tool)

#### `browser_pdf_save`
**Classification:** LOCAL
Save the current page as a PDF file. Requires the `pdf` capability flag.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `filename` | string | no | Output filename (defaults to auto-generated name) |

**Returns:** Path to the saved PDF file.

```
browser_pdf_save()
browser_pdf_save(filename: "report-2026-02-13.pdf")
```

---

### Setup (1 tool)

#### `browser_install`
**Classification:** LOCAL
Install the Playwright browser binary (Chromium). Run once after first setup.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| *(none)* | -- | -- | -- |

**Returns:** Confirmation that the browser was installed.

```
browser_install()
```

---

### Vision / Coordinate-Based (3 tools)

These tools require the `vision` capability flag and work with pixel coordinates instead of accessibility refs. Use them when elements lack proper accessibility labels or for canvas/WebGL content.

#### `browser_mouse_move_xy`
**Classification:** LOCAL
Move the mouse cursor to specific x,y coordinates on the page.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `x` | number | yes | X coordinate in pixels |
| `y` | number | yes | Y coordinate in pixels |

**Returns:** Page snapshot after mouse move.

```
browser_mouse_move_xy(x: 500, y: 300)
```

#### `browser_mouse_click_xy`
**Classification:** LOCAL
Click at specific x,y coordinates. Supports left, right, and middle click.

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `x` | number | yes | X coordinate in pixels |
| `y` | number | yes | Y coordinate in pixels |
| `button` | string | no | "left" (default), "right", or "middle" |

**Returns:** Page snapshot after click.

```
browser_mouse_click_xy(x: 500, y: 300)
browser_mouse_click_xy(x: 500, y: 300, button: "right")
```

#### `browser_mouse_drag_xy`
**Classification:** LOCAL
Drag from one coordinate to another (e.g., drawing on a canvas, resizing elements).

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `startX` | number | yes | Starting X coordinate |
| `startY` | number | yes | Starting Y coordinate |
| `endX` | number | yes | Ending X coordinate |
| `endY` | number | yes | Ending Y coordinate |

**Returns:** Page snapshot after drag.

```
browser_mouse_drag_xy(startX: 100, startY: 200, endX: 400, endY: 200)
```

---

## Common Patterns

### 1. Form Filling Pattern

Fill out and submit a web form (login, registration, contact forms, etc.).

```
Step 1: Navigate to the form page
  -> browser_navigate(url: "https://example.com/register")

Step 2: Take a snapshot to discover form fields and their refs
  -> browser_snapshot()

Step 3: Fill the entire form at once
  -> browser_fill_form(
       formData: [
         {"ref": "e5", "value": "Jane Smith"},
         {"ref": "e6", "value": "jane@example.com"},
         {"ref": "e7", "value": "StrongPass!99"}
       ],
       submit: false
     )

Step 4: Select any dropdown values
  -> browser_select_option(element: "Country", ref: "e8", values: ["CA"])

Step 5: Upload files if needed
  -> browser_file_upload(paths: ["/Users/me/avatar.jpg"], ref: "e9")

Step 6: Submit the form
  -> browser_click(element: "Register button", ref: "e10")

Step 7: Wait for confirmation
  -> browser_wait_for(text: "Registration successful")

Step 8: Verify the result
  -> browser_snapshot()
```

**Tips:**
- Use `browser_fill_form` over individual `browser_type` calls when filling multiple fields -- it is faster and more reliable.
- Always snapshot before interacting to get fresh refs.
- Set `submit: true` on `browser_fill_form` only if the form has a standard submit action.

---

### 2. Data Extraction Pattern

Scrape structured data from a web page (tables, lists, product catalogs).

```
Step 1: Navigate to the data page
  -> browser_navigate(url: "https://example.com/products")

Step 2: Wait for dynamic content to load
  -> browser_wait_for(text: "Showing results")

Step 3: Take a snapshot to read page content
  -> browser_snapshot()
  # The accessibility tree contains text content of all elements

Step 4: For complex extraction, use JavaScript
  -> browser_evaluate(expression: "
       JSON.stringify(
         Array.from(document.querySelectorAll('table tbody tr')).map(row => ({
           name: row.cells[0].textContent,
           price: row.cells[1].textContent,
           stock: row.cells[2].textContent
         }))
       )
     ")

Step 5: If data spans multiple pages, click pagination
  -> browser_click(element: "Next page", ref: "e50")
  -> browser_wait_for(text: "Page 2")
  -> browser_snapshot()

Step 6: Check network requests for API endpoints
  -> browser_network_requests()
  # May reveal JSON API endpoints you can call directly
```

**Tips:**
- `browser_snapshot()` returns the accessibility tree which is often sufficient for reading text content.
- Use `browser_evaluate` with `JSON.stringify` for structured extraction of tables and lists.
- Check `browser_network_requests()` to discover underlying APIs that may be easier to use than scraping.

---

### 3. Screenshot / Testing Pattern

Visually test a web app across different viewport sizes or capture evidence.

```
Step 1: Navigate to the page under test
  -> browser_navigate(url: "https://example.com/dashboard")

Step 2: Wait for full load
  -> browser_wait_for(event: "load")

Step 3: Desktop screenshot
  -> browser_resize(width: 1920, height: 1080)
  -> browser_take_screenshot()

Step 4: Tablet screenshot
  -> browser_resize(width: 768, height: 1024)
  -> browser_take_screenshot()

Step 5: Mobile screenshot
  -> browser_resize(width: 375, height: 812)
  -> browser_take_screenshot()

Step 6: Check for console errors
  -> browser_console_messages()

Step 7: Check for failed network requests
  -> browser_network_requests()

Step 8: Save as PDF for records
  -> browser_resize(width: 1920, height: 1080)
  -> browser_pdf_save(filename: "dashboard-test-2026-02-13.pdf")
```

**Tips:**
- Always wait for full page load before taking screenshots.
- Resize before screenshotting to test responsive layouts.
- Check console messages for JavaScript errors that indicate bugs.
- Check network requests for failed API calls (4xx/5xx status codes).

---

### 4. Navigation + Wait Pattern

Navigate through a multi-step flow (checkout, wizard, onboarding) where each step loads dynamically.

```
Step 1: Start at page 1
  -> browser_navigate(url: "https://example.com/checkout")
  -> browser_wait_for(text: "Shipping Address")
  -> browser_snapshot()

Step 2: Fill step 1 and proceed
  -> browser_fill_form(formData: [...], submit: false)
  -> browser_click(element: "Continue to Payment", ref: "e20")

Step 3: Wait for step 2 to load (do NOT use a time-based wait)
  -> browser_wait_for(text: "Payment Method")
  -> browser_snapshot()

Step 4: Fill step 2 and proceed
  -> browser_type(element: "Card number", ref: "e25", text: "4111111111111111")
  -> browser_click(element: "Place Order", ref: "e30")

Step 5: Handle confirmation dialog if any
  -> browser_handle_dialog(accept: true)

Step 6: Wait for final confirmation
  -> browser_wait_for(text: "Order confirmed")
  -> browser_snapshot()

Step 7: Go back to verify history works
  -> browser_navigate_back()
  -> browser_snapshot()
```

**Tips:**
- Always prefer `browser_wait_for(text: ...)` over `browser_wait_for(time: ...)` -- text waits are deterministic.
- Snapshot after every navigation or state change to get fresh refs.
- Use `browser_handle_dialog` proactively when you expect confirmation dialogs.

---

### 5. Multi-Tab Pattern

Work with multiple browser tabs (e.g., compare two pages, open links in new tabs).

```
Step 1: Open the first page
  -> browser_navigate(url: "https://example.com/page-a")
  -> browser_snapshot()

Step 2: Click a link that opens a new tab
  -> browser_click(element: "Open in new tab link", ref: "e15")

Step 3: List tabs to see what is open
  -> browser_tabs()
  # Output shows [0] Page A, [1] Page B

Step 4: The new tab is now active -- snapshot it
  -> browser_snapshot()

Step 5: Extract data from the new tab
  -> browser_evaluate(expression: "document.querySelector('h1').textContent")

Step 6: Close the second tab and return to the first
  -> browser_close()

Step 7: Verify we are back on the first tab
  -> browser_tabs()
  -> browser_snapshot()
```

**Tips:**
- `browser_tabs()` lists all open tabs -- use it to track which tab is active.
- After clicking a link that opens a new tab, the new tab becomes the active one.
- `browser_close()` closes the current tab and switches to the previous one.
- The `tabs` capability flag must be enabled for multi-tab operations.

---

## Workflow Examples

### Login and Scrape a Dashboard

```
browser_navigate(url: "https://app.example.com/login")
browser_snapshot()
browser_fill_form(formData: [
  {"ref": "e3", "value": "admin@example.com"},
  {"ref": "e4", "value": "password123"}
], submit: true)
browser_wait_for(text: "Dashboard")
browser_snapshot()  # Read dashboard content from accessibility tree
browser_evaluate(expression: "JSON.stringify({
  totalUsers: document.querySelector('.stat-users').textContent,
  revenue: document.querySelector('.stat-revenue').textContent
})")
```

### Test a Local Development Server

```
browser_navigate(url: "http://localhost:3000")
browser_wait_for(event: "load")
browser_take_screenshot()
browser_console_messages()  # Check for errors
browser_resize(width: 375, height: 812)
browser_take_screenshot()  # Mobile view
browser_resize(width: 1920, height: 1080)
```

### Fill a Multi-Step Wizard

```
browser_navigate(url: "https://example.com/onboarding")
browser_wait_for(text: "Step 1")
browser_snapshot()
browser_fill_form(formData: [...], submit: false)
browser_click(element: "Next", ref: "e20")
browser_wait_for(text: "Step 2")
browser_snapshot()
browser_select_option(element: "Plan", ref: "e25", values: ["pro"])
browser_click(element: "Next", ref: "e30")
browser_wait_for(text: "Step 3")
browser_snapshot()
browser_file_upload(paths: ["/tmp/logo.png"], ref: "e35")
browser_click(element: "Finish", ref: "e40")
browser_wait_for(text: "Welcome")
```

### Debug a Failed API Call

```
browser_navigate(url: "https://app.example.com/dashboard")
browser_wait_for(event: "load")
browser_network_requests()  # Find failed requests (4xx, 5xx)
browser_console_messages()  # Check for error logs
browser_evaluate(expression: "JSON.stringify(performance.getEntriesByType('resource').filter(r => r.responseStatus >= 400))")
```

### Save a Page as PDF

```
browser_navigate(url: "https://example.com/report")
browser_wait_for(text: "Report Generated")
browser_resize(width: 1200, height: 800)  # Set a good print width
browser_pdf_save(filename: "quarterly-report.pdf")
```

---

## Troubleshooting

### "ref not found" or "element not found"
**Cause:** The page changed since the last snapshot, invalidating refs.
**Fix:** Always call `browser_snapshot()` immediately before any ref-based interaction. Refs are ephemeral and regenerated on every page change.

### Page loads but snapshot is empty or minimal
**Cause:** Content loaded asynchronously after the initial page render.
**Fix:** Use `browser_wait_for(text: "expected content")` or `browser_wait_for(time: 2000)` before taking a snapshot.

### Dialog blocks interaction
**Cause:** An alert, confirm, or prompt dialog is open, preventing other operations.
**Fix:** Call `browser_handle_dialog(accept: true)` (or `false`) to dismiss it before continuing.

### File upload does nothing
**Cause:** The element ref does not point to a `<input type="file">` element.
**Fix:** Snapshot the page and look for the actual file input element (it may be hidden). Use `browser_evaluate` to find it: `document.querySelector('input[type=file]')`.

### Vision tools (mouse_move_xy, mouse_click_xy) not available
**Cause:** The `vision` capability flag is not enabled.
**Fix:** Restart the MCP server with `--caps core,tabs,pdf,vision`.

### PDF save fails
**Cause:** The `pdf` capability flag is not enabled.
**Fix:** Restart the MCP server with `--caps core,tabs,pdf`.

### Browser not installed
**Cause:** Playwright browsers have not been downloaded.
**Fix:** Call `browser_install()` or run `npx playwright install chromium` from the terminal.

### Page takes too long to load
**Cause:** Network timeout or heavy page.
**Fix:** Use `browser_wait_for(time: 10000)` for a longer wait, or check `browser_network_requests()` to see what is stalling.

### Cannot interact with iframe content
**Cause:** Accessibility snapshots may not include iframe internals by default.
**Fix:** Use `browser_evaluate` or `browser_run_code` to reach into iframe content: `document.querySelector('iframe').contentDocument.querySelector(...)`.

### Multi-tab operations fail
**Cause:** The `tabs` capability flag is not enabled.
**Fix:** Restart the MCP server with `--caps core,tabs`.

---

## Update Procedure

Since this skill documents a live MCP server (not a converted one), updates follow the MCP server update path:

```bash
# Update the Playwright MCP server
npm update -g @anthropic/playwright-mcp

# Update Playwright browsers
npx playwright install chromium

# Verify
npx @anthropic/playwright-mcp --version
```

After updating, check the [Playwright MCP changelog](https://github.com/microsoft/playwright-mcp/releases) for new tools or parameter changes, and update this SKILL.md accordingly.
