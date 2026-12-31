/// Runs in the reader's existing document, using the same text offsets as
/// pagination and annotations. The temporary marker never wraps book text.
enum ReadAloudScript {
    static let source = #"""
    function readAloudBlocks(requestedStart, requestedEnd) {
        const root = getReaderBookRoot();
        const segments = buildTextSegments();
        // A hidden element reports a zero rectangle on the current page. Exclude
        // it before locating the first visible word, but keep the original offsets.
        const readable = segments.filter(segment => {
            if (segment.end <= (requestedStart ?? 0) || segment.start >= (requestedEnd ?? Infinity) ||
                !root.contains(segment.node) || isIgnoredReaderNode(segment.node)) { return false; }
            const parent = segment.node.parentElement;
            const link = parent.closest('a');
            if (parent.closest('rt,rp,[hidden],[aria-hidden="true"],svg,canvas') ||
                (link && hasFootnoteHint(link, true))) { return false; }
            return parent.getClientRects().length && getComputedStyle(parent).visibility === 'visible';
        });
        const start = requestedStart ?? firstReadingOffset(displayedPage, segments, readable);
        if (start === null) { return []; }
        const end = requestedEnd ?? Infinity;
        const blocks = [];
        let previousBlock = null;
        const blockSelector = 'p,h1,h2,h3,h4,h5,h6,li,pre,dt,dd,blockquote,div,td,th,figcaption,article,section';
        for (const segment of readable) {
            if (segment.end <= start) { continue; }
            const parent = segment.node.parentElement;
            const block = parent.closest(blockSelector);
            const offset = Math.max(start, segment.start);
            const value = segment.node.data.slice(offset - segment.start, end - segment.start);
            const previous = blocks[blocks.length - 1];
            const followsBreak = segment.node.previousSibling?.nodeName === 'BR';
            if (previous && block === previousBlock && !followsBreak) {
                // Keep ignored note references the same UTF-16 length as the original.
                const gap = offset - previous.offset - previous.text.length;
                previous.text += ' '.repeat(Math.max(0, gap)) + value;
            } else {
                blocks.push({offset, text: value});
            }
            previousBlock = block;
        }
        if (requestedEnd !== null) {
            clearSelectionLockState();
            clearNativeSelectionOnly();
            hideSelectionVisualOverlay('readAloud', null);
        }
        return blocks.filter(block => block.text.trim());
    }

    function markReadAloud(start, end) {
        const name = 'lanread-speech';
        CSS.highlights?.delete(name);
        document.querySelectorAll('[data-lanread-speech]').forEach(item => item.remove());
        if (start === null) { return null; }
        const segments = buildTextSegments();
        const range = buildRangeFromOffsets(start, end, segments);
        if (!range) { return null; }
        const page = estimatePageIndexForOffset(start, segments);
        if (CSS.highlights && typeof Highlight !== 'undefined') {
            CSS.highlights.set(name, new Highlight(range));
        } else {
            for (const rect of range.getClientRects()) {
                if (rect.width < 1 || rect.height < 1) { continue; }
                const mark = document.createElement('div');
                mark.dataset.lanreadSpeech = '';
                mark.setAttribute('aria-hidden', 'true');
                Object.assign(mark.style, {
                    position: 'absolute', pointerEvents: 'none', background: 'var(--reader-selection)',
                    left: (rect.left + getScrollLeft()) + 'px', top: (rect.top + window.scrollY) + 'px',
                    width: rect.width + 'px', height: rect.height + 'px'
                });
                document.body.appendChild(mark);
            }
        }
        return page === null ? null : firstPageOfSpread(page);
    }
    """#
}
