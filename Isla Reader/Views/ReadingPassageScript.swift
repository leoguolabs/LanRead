import Foundation

/// These operations use the reader's existing UTF-16 offsets and never change the native selection.
enum ReadingPassageScript {
    private static let readableSegments = #"""
    const root = getReaderBookRoot();
    const segments = buildTextSegments();
    const readable = segments.filter(segment => {
        const node = segment.node;
        const parent = node.parentElement;
        if (!root.contains(node) || isIgnoredReaderNode(node) ||
            parent.closest('rt,rp,[hidden],[aria-hidden="true"],svg,canvas')) { return false; }
        const link = parent.closest('a');
        if (link && hasFootnoteHint(link, true)) { return false; }
        return parent.getClientRects().length && getComputedStyle(parent).visibility === 'visible';
    });
    """#

    static let visiblePage = #"""
    (() => {
        \#(readableSegments)
        const start = firstReadingOffset(displayedPage, segments, readable);
        if (start == null) { return { page: displayedPage, text: '' }; }
        const next = displayedPage + pagesPerSpread;
        const end = next < measuredPages ? firstReadingOffset(next, segments, readable) : null;
        let text = '', block = null;
        for (const segment of readable) {
            if (segment.end <= start) { continue; }
            if (segment.start >= (end ?? Infinity) || text.length >= 6000) { break; }
            const paragraph = segment.node.parentElement.closest('p,h1,h2,h3,h4,h5,h6,li,div,blockquote,td');
            if (block && block !== paragraph) { text += '\n'; }
            block = paragraph;
            text += segment.node.data.slice(Math.max(0, start - segment.start), (end ?? segment.end) - segment.start);
        }
        return { page: displayedPage, text: text.slice(0, 6000) };
    })()
    """#

    /// The plain text saved by the EPUB parser and the rendered DOM can differ in
    /// whitespace and typography. Map a folded match back to the actual DOM nodes.
    static let search = #"""
    \#(readableSegments)
    if (!readable.length) { return null; }
    const fold = text => text.normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase().replace(/\s+/gu, ' ');
    const needle = fold(term).trim();
    if (!needle) { return null; }
    // Keep hidden text out of matches without moving any of the offsets.
    const visible = new Set(readable);
    const text = segments.map(s => visible.has(s) ? s.node.data : ' '.repeat(s.length)).join('');
    let start = text.indexOf(term);
    let end = start + term.length;
    if (start < 0 || text.slice(0, start).toLowerCase().includes(term.toLowerCase())) {
        const folded = fold(text);
        const match = folded.indexOf(needle);
        if (match < 0) { return null; }
        let position = 0, offset = 0, lastSpace = false;
        for (const character of text) {
            const part = fold(character);
            if (part && !(part === ' ' && lastSpace)) {
                if (position <= match) { start = offset; }
                position += part.length;
                lastSpace = part === ' ';
            }
            offset += character.length;
            if (position >= match + needle.length) { end = offset; break; }
        }
    }
    const page = estimatePageIndexForOffset(start, segments);
    if (page == null) { return null; }
    if (window.CSS?.highlights && window.Highlight) {
        const range = buildRangeFromOffsets(start, end, segments);
        if (range) { CSS.highlights.set('lanread-search', new Highlight(range)); }
    }
    return firstPageOfSpread(page);
    """#
}
