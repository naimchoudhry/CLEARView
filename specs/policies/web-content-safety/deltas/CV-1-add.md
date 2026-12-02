---
kind: add
clauses: { add: ["1.1", "1.2", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2"] }
ticket: CV-1
tier: 2
emergency: false
visible: false
---
Why: CLEARView 1.0 shows documents written by anyone in a web view, so what their content can do needs limits
from the first version.

Expected radius: markdown-view (new unit).

Open questions for Gate 1:
- 2.4 and the wider 1.1 and 1.2 come from the backward check (`findings/CV-1.md`): hardening the code had that no
  clause asked for, kept and written down.
- 3.1: for a single file opened on its own, the opened folder is the file's own folder, so the page may ask for
  any file beside it (today only images can be asked for, and the sandbox gives CLEARView that one file only).
- 3.1: any regular file in the opened folder is served when the page asks for it, whatever its type (`.env`,
  `.git/config`). Today only images can ask, since the page's policy allows no other loads. Should the file server
  serve images only?
- A crashed web content process leaves the pane blank until another folder or file is opened (2.1 allows the
  page's first load only). Should the view reload its page after a crash?
