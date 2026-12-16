// clear-implements: markdown-view#1.2
// clear-implements: markdown-view#1.3
// clear-implements: markdown-view#1.5
// clear-implements: markdown-view#1.6
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
// clear-implements: markdown-view#1.10
// clear-implements: markdown-view#1.11
// clear-implements: markdown-view#2.3
// clear-implements: markdown-view#3.1
// clear-implements: markdown-view#4.3
// clear-implements: markdown-view#4.4
// clear-implements: markdown-view#6.1
// clear-implements: markdown-view#6.2
// clear-implements: markdown-view#6.3
// clear-implements: markdown-view#6.4
// clear-implements: markdown-view#6.5
// clear-implements: markdown-view#6.6
// clear-implements: markdown-view#6.7
// clear-implements: markdown-view#6.8
// clear-implements: markdown-view#6.9
// clear-implements: markdown-view#6.12
// clear-implements: web-content-safety#1.1
// clear-implements: web-content-safety#1.2
// clear-implements: web-content-safety#2.2
// The page's own script. The app injects it as a user script after Markdown Studio's converter (`Markdown`) and
// tokenizer (`Syntax`); the page's Content-Security-Policy lets no other script run.
(() => {
  'use strict';

  const content = document.getElementById('document');
  const base = document.getElementById('base');

  // Elements a document may not bring into the page.
  const BLOCKED = 'script, iframe, frame, frameset, object, embed, applet, style, link, meta, base, form, portal';

  // Whether an attribute's value is an address that would run script. As the URL parser does, it ignores tabs and
  // line breaks anywhere and control characters and spaces in front, so "java\tscript:" counts; a value without the
  // colon, such as `data-lang="javascript"`, doesn't.
  function runsScript(value) {
    const address = value.replace(/[\t\n\r]/g, '').replace(/^[\u0000- ]+/, '');
    return /^(?:javascript|vbscript):/i.test(address) || /^data:\s*text\/html/i.test(address);
  }

  // Shows a document: the converter's HTML, made safe and read-only while still inert, with its code coloured,
  // scrolled to the top, or, for a new version of the document already shown (`keepPlace`), where the reader was, as
  // far as the new content reaches. `baseAddress` is the document's folder, which relative image addresses resolve
  // against. With a search active, it searches the new content again and returns the result (`searchAgain`);
  // otherwise null. The converter's front matter block (1.11) comes first in its HTML, so it's the first child here,
  // kept as the converter made it, less its `contenteditable`.
  function show(markdown, baseAddress, keepPlace) {
    const place = keepPlace ? window.scrollY : 0;
    base.href = baseAddress;
    const template = document.createElement('template');
    try {
      template.innerHTML = markdown ? Markdown.toHTML(markdown) : '';
    } catch (error) {
      // A document the converter can't handle is still readable, as plain text.
      template.content.replaceChildren(document.createTextNode(markdown));
    }
    const fragment = template.content;
    fragment.querySelectorAll(BLOCKED).forEach(element => element.remove());
    for (const element of fragment.querySelectorAll('*')) {
      for (const attribute of [...element.attributes]) {
        const name = attribute.name.toLowerCase();
        if (name.startsWith('on') || name === 'srcdoc' || name === 'formaction' || name === 'contenteditable'
            || runsScript(attribute.value)) {
          element.removeAttribute(attribute.name);
        }
      }
    }
    // Form controls are read-only: checkboxes keep whether they're checked, and nothing can be typed or chosen.
    fragment.querySelectorAll('input, textarea, select, button').forEach(control => { control.disabled = true; });
    content.replaceChildren(fragment);
    wrapLooseText();
    giveHeadingsIDs();
    applySyntaxHighlighting();
    window.scrollTo(0, place);
    return findState ? searchAgain(keepPlace) : null;
  }

  // WebKit paints no CSS highlight on text that lies directly in an element that also holds a block, such as a list
  // item's text above its nested list, so a match there would show no colour (6.12). Each such text gets a plain
  // <span> of its own, as the document is shown, which changes neither the text nor, for what Markdown makes, the
  // layout. Any child that isn't laid out inline counts as a block, such as a table's row.
  const INLINE_DISPLAY = /^(inline|ruby|none)/;

  function wrapLooseText() {
    const holdsBlock = new Map();
    const loose = [];
    const walker = document.createTreeWalker(content, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node; node = walker.nextNode()) {
      const parent = node.parentElement;
      if (!parent.firstElementChild || !(parent instanceof HTMLElement) || !node.nodeValue.trim()) continue;
      if (!holdsBlock.has(parent)) {
        holdsBlock.set(parent, [...parent.children].some(child => !INLINE_DISPLAY.test(getComputedStyle(child).display)));
      }
      if (holdsBlock.get(parent)) loose.push(node);
    }
    for (const node of loose) {
      const span = document.createElement('span');
      node.replaceWith(span);
      span.append(node);
    }
  }

  // Each heading gets an id as GitHub gives one: its text in lower case, with everything but letters, digits, spaces,
  // hyphens and underscores removed and each space made a hyphen; a repeated id gets "-1", "-2" and so on. A heading
  // that already has an id keeps it (7.1).
  function giveHeadingsIDs() {
    const used = new Map();
    for (const heading of content.querySelectorAll('h1, h2, h3, h4, h5, h6')) {
      if (heading.id) continue;
      const slug = heading.textContent.trim().toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-');
      const count = used.get(slug) || 0;
      used.set(slug, count + 1);
      heading.id = count ? `${slug}-${count}` : slug;
    }
  }

  // The element an in-page address such as "#usage" names in the page's own content, or null (7.2).
  function inPageTarget(href) {
    if (!href || !href.startsWith('#') || href.length < 2) return null;
    let id;
    try { id = decodeURIComponent(href.slice(1)); } catch { return null; }
    const target = document.getElementById(id);
    return target && target !== content && content.contains(target) ? target : null;
  }

  // Every click on a link is the app's to act on; the page never follows a link or opens a window. A link to a heading
  // in the page itself scrolls there instead (7.2).
  document.addEventListener('click', event => {
    const link = event.target instanceof Element ? event.target.closest('a[href], area[href]') : null;
    if (!link) return;
    event.preventDefault();
    const target = inPageTarget(link.getAttribute('href'));
    if (target) {
      target.scrollIntoView({ block: 'start' });
      return;
    }
    window.webkit.messageHandlers.link.postMessage(link.getAttribute('href'));
  }, true);

  // Syntax colouring, as Markdown Studio's rendered pane does it: CSS highlights over ranges of the code's text, so
  // the code's DOM and text never change.
  function codeLanguage(pre) {
    return pre.getAttribute('data-lang') || ((pre.querySelector('code')?.className || '').match(/language-(\S+)/) || [])[1];
  }

  // The code block's text, with line breaks from <br>s, and a map back to its text nodes.
  function codeTextIndex(pre) {
    const segments = [];
    let text = '';
    const walker = document.createTreeWalker(pre, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
    for (let node = walker.nextNode(); node; node = walker.nextNode()) {
      if (node.nodeType === Node.ELEMENT_NODE) {
        if (node.tagName === 'BR') text += '\n';
        continue;
      }
      segments.push({ node, start: text.length });
      text += node.nodeValue;
    }
    return { text, segments };
  }

  // The index of the segment an offset falls in: for an end, the last segment starting before it; for a start, the
  // last starting at or before it.
  function segmentIndexAt(segments, offset, isEnd) {
    let low = 0;
    let high = segments.length - 1;
    while (low < high) {
      const mid = (low + high + 1) >> 1;
      const start = segments[mid].start;
      if (start < offset || (!isEnd && start === offset)) low = mid; else high = mid - 1;
    }
    return low;
  }

  function positionAt(segments, offset, isEnd) {
    const segment = segments[segmentIndexAt(segments, offset, isEnd)];
    return [segment.node, Math.min(offset - segment.start, segment.node.nodeValue.length)];
  }

  function applySyntaxHighlighting() {
    if (!window.CSS?.highlights) return;
    const highlights = new Map(Syntax.TYPES.map(type => [type, new Highlight()]));
    for (const pre of content.querySelectorAll('pre')) {
      const language = codeLanguage(pre);
      const definition = language && Syntax.language(language);
      if (!definition) continue;
      const { text, segments } = codeTextIndex(pre);
      if (!segments.length) continue;
      for (const token of Syntax.tokenize(text, definition)) {
        const range = document.createRange();
        range.setStart(...positionAt(segments, token.start, false));
        range.setEnd(...positionAt(segments, token.end, true));
        highlights.get(token.type)?.add(range);
      }
    }
    for (const [type, highlight] of highlights) {
      if (highlight.size) CSS.highlights.set(`syntax-${type}`, highlight);
      else CSS.highlights.delete(`syntax-${type}`);
    }
  }

  // Finding, as Markdown Studio's rendered pane does it: matches are ranges of the document's text, shown with CSS
  // highlights, so the document's text and markup never change.
  const BLOCK_BREAKS = new Set(['P', 'DIV', 'LI', 'H1', 'H2', 'H3', 'H4', 'H5', 'H6', 'PRE', 'BLOCKQUOTE',
    'TD', 'TH', 'TR', 'TABLE', 'UL', 'OL', 'HR', 'BR', 'DT', 'DD', 'FIGCAPTION', 'SUMMARY']);
  // Elements whose text isn't shown.
  const UNSHOWN = new Set(['NOSCRIPT', 'TEMPLATE']);
  const WORD_CHAR = '[\\p{L}\\p{N}_]';
  let findState = null; // { search, matches: [Range], current } (current -1 for none), or null with no search active

  function buildRegExp(search) {
    // 'm': ^ and $ also match at each "\n", between blocks.
    const flags = 'gmu' + (search.matchCase ? '' : 'i');
    let pattern = search.usesRegularExpression ? search.query : search.query.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    // The query has to be valid on its own: the mode's brackets could otherwise close a stray one, as in ")(".
    new RegExp(pattern, flags);
    // A group of its own: WebKit cuts a bare pattern of the form .*X.* short at a line break, even where X matches the
    // "\n" (as [^ ] does), which a group stops; in JavaScript the group changes nothing.
    pattern = `(?:${pattern})`;
    if (search.mode === 'startsWith' || search.mode === 'wholeWord') pattern = `(?<!${WORD_CHAR})(?:${pattern})`;
    if (search.mode === 'endsWith' || search.mode === 'wholeWord') pattern = `(?:${pattern})(?!${WORD_CHAR})`;
    return new RegExp(pattern, flags);
  }

  // The document's shown text in document order, with "\n" before each block, and a map back to its text nodes.
  function findTextIndex() {
    const segments = [];
    let text = '';
    const walker = document.createTreeWalker(content, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT, {
      acceptNode: node => (UNSHOWN.has(node.nodeName) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT),
    });
    for (let node = walker.nextNode(); node; node = walker.nextNode()) {
      if (node.nodeType === Node.ELEMENT_NODE) {
        if (BLOCK_BREAKS.has(node.tagName) && text && !text.endsWith('\n')) text += '\n';
        continue;
      }
      segments.push({ node, start: text.length });
      text += node.nodeValue;
    }
    return { text, segments };
  }

  // Where a match ending at `offset` ends. A "\n" added before a block lies between the text before it and the text
  // after it, so a match ending just after one ends where the next text starts, or at the end of #document.
  function matchEndAt(segments, offset) {
    const index = segmentIndexAt(segments, offset, true);
    const segment = segments[index];
    if (offset - segment.start <= segment.node.nodeValue.length) return [segment.node, offset - segment.start];
    const next = segments[index + 1];
    return next ? [next.node, 0] : [content, content.childNodes.length];
  }

  // Where the page's selection starts, or null when there is none.
  function selectionStart() {
    const selection = window.getSelection();
    if (!selection?.rangeCount) return null;
    const range = selection.getRangeAt(0);
    return range.startContainer.isConnected ? range : null;
  }

  // Finds `search` in the shown document and highlights the matches. `keep` is the match to make current: undefined
  // for the first match at or after the start of the page's selection, or the first match; an index, kept as far as
  // the matches reach; or -1 for none.
  function runFind(search, keep) {
    const regex = buildRegExp(search);
    const { text, segments } = findTextIndex();
    const matches = [];
    for (const match of text.matchAll(regex)) {
      if (!match[0].length) continue;
      const range = document.createRange();
      range.setStart(...positionAt(segments, match.index, false));
      range.setEnd(...matchEndAt(segments, match.index + match[0].length));
      matches.push(range);
    }
    let current = -1;
    if (matches.length) {
      if (keep === undefined) {
        const start = selectionStart();
        current = start ? matches.findIndex(range => range.compareBoundaryPoints(Range.START_TO_START, start) >= 0) : 0;
        if (current < 0) current = 0;
      } else if (keep >= 0) {
        current = Math.min(keep, matches.length - 1);
      }
    }
    findState = { search, matches, current };
    highlightFind();
  }

  function highlightFind() {
    if (!window.CSS?.highlights) return;
    CSS.highlights.delete('find');
    CSS.highlights.delete('find-current');
    if (!findState?.matches.length) return;
    const all = new Highlight(...findState.matches);
    all.priority = 1; // above the syntax colours
    CSS.highlights.set('find', all);
    const current = findState.matches[findState.current];
    if (current) {
      const highlight = new Highlight(current);
      highlight.priority = 2;
      CSS.highlights.set('find-current', highlight);
    }
  }

  // Scrolls the current match a third of the way down the view when it lies less than 40 px inside the view's top or
  // bottom, or outside the view.
  function revealCurrentMatch() {
    const match = findState?.matches[findState.current];
    if (!match) return;
    const rect = match.getBoundingClientRect();
    if (rect.top < 40 || rect.bottom > window.innerHeight - 40) {
      window.scrollTo({ top: window.scrollY + rect.top - window.innerHeight / 3 });
    }
  }

  function findResult(error = null) {
    return JSON.stringify({
      count: findState?.matches.length ?? 0,
      current: findState && findState.current >= 0 ? findState.current : null,
      error,
    });
  }

  // Finds a search ({ query, matchCase, usesRegularExpression, mode }) and reveals the current match; null, or an
  // empty query, ends the search.
  function find(search) {
    if (!search || !search.query) {
      findState = null;
      highlightFind();
      return findResult();
    }
    try {
      runFind(search);
    } catch (error) {
      findState = null;
      highlightFind();
      return findResult(String(error?.message ?? error));
    }
    revealCurrentMatch();
    return findResult();
  }

  // Makes the match at `index` current and reveals it; an index with no match changes nothing.
  function selectMatch(index) {
    if (!findState?.matches[index]) return findResult();
    findState.current = index;
    highlightFind();
    revealCurrentMatch();
    return findResult();
  }

  // The active search, run again over a newly shown document without revealing a match: the same document keeps the
  // current match's index, as far as the matches reach; another has no current match.
  function searchAgain(sameDocument) {
    runFind(findState.search, sameDocument ? findState.current : -1);
    return findResult();
  }

  window.clearView = Object.freeze({ show, find, selectMatch });
})();
