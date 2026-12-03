// clear-implements: markdown-view#1.1
// clear-implements: markdown-view#1.2
// clear-implements: markdown-view#1.3
// clear-implements: markdown-view#1.5
// clear-implements: markdown-view#1.6
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
// clear-implements: markdown-view#2.3
// clear-implements: markdown-view#3.1
// clear-implements: markdown-view#4.2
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
  // against.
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
    applySyntaxHighlighting();
    window.scrollTo(0, place);
    return true;
  }

  // Every click on a link is the app's to act on; the page never follows a link or opens a window.
  document.addEventListener('click', event => {
    const link = event.target instanceof Element ? event.target.closest('a[href], area[href]') : null;
    if (!link) return;
    event.preventDefault();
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

  function positionAt(segments, offset, isEnd) {
    let low = 0;
    let high = segments.length - 1;
    while (low < high) {
      const mid = (low + high + 1) >> 1;
      const start = segments[mid].start;
      if (start < offset || (!isEnd && start === offset)) low = mid; else high = mid - 1;
    }
    const segment = segments[low];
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

  window.clearView = Object.freeze({ show });
})();
