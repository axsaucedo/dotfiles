// The terminal Joplin in the colours of ph (the phactory multiplexer). Joplin has no style file: its colours are
// fixed in the code, all from the terminal's 16. This is loaded before it (node -r phactory.js .../bin/joplin) and
// changes them where they are written to the screen. Joplin's own files stay as they are.
//
// In a ph pane in Ghostty, ph's shader lights exactly `neon` and what stands on exactly `deep`.
const Module = require('module');

const fg = hex => '\x1b[38;2;' + rgb(hex) + 'm';
const bg = hex => '\x1b[48;2;' + rgb(hex) + 'm';
const rgb = hex => [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16)).join(';');
const neon = '#b82cff', deep = '#370d4d', ink = '#0d0214';

const colours = {
	'\x1b[47m\x1b[30m': bg(neon) + fg(ink), // the selected row, in the list you are in
	'\x1b[100m\x1b[30m': bg(deep) + fg(neon), // the selected row of the other list
	'\x1b[37m': fg(neon), // the border you are in
	'\x1b[90m': fg('#968eaf'), // the other borders, quotes
	'\x1b[35m': fg('#ff6ec7'), // # heading
	'\x1b[32m': fg('#b98aff'), // ## heading
	'\x1b[36m': fg('#6fe0ff'), // ### heading, `code`
	'\x1b[33m': fg('#ffa6dc'), // in code blocks, as the four that follow
	'\x1b[34m': fg('#5aabff'), // links too
	'\x1b[31m': fg('#ff6ec7'),
	'\x1b[94m': fg('#5aabff'),
	'\x1b[95m': fg('#b98aff'),
};
const find = new RegExp(Object.keys(colours).map(c => c.replaceAll('[', '\\[')).join('|'), 'g');
const lines = { '-': '─', '.': '─', '|': '│', '│': '│' };

let statusBar = false; // while the bottom line is drawn, its grey is the band

function dress(name, exported) {
	if (name === 'tkwidgets/framework/TermWrapper.js') {
		const p = exported.prototype, { write, drawHLine, drawVLine } = p;
		p.write = function(s) {
			s = String(s);
			if (statusBar) s = s.replace(/\x1b\[90m/g, bg(deep) + fg(neon)).replace(/\x1b\[39m/g, '\x1b[39m\x1b[49m');
			s = s.replace(/^(\x1b\[(37|90)m)'/, '$1┴'); // the corner of a border
			return write.call(this, s.replace(find, c => colours[c]));
		};
		const solid = c => c.replace(/(m|^)([-.|│])/, (_, a, b) => a + lines[b]);
		p.drawHLine = function(x, y, n, c) { return drawHLine.call(this, x, y, n, solid(c)); };
		p.drawVLine = function(x, y, n, c) { return drawVLine.call(this, x, y, n, solid(c)); };
	}
	if (name === './gui/StatusBarWidget') {
		const p = exported.default.prototype, render = p.render;
		p.render = function() {
			statusBar = true;
			try { return render.call(this); } finally { statusBar = false; }
		};
	}
}

const load = Module._load, done = new Set();
Module._load = function(name, ...rest) {
	const exported = load.call(this, name, ...rest);
	if (!done.has(name) && /TermWrapper\.js$|\/StatusBarWidget$/.test(name)) {
		done.add(name);
		dress(name, exported);
	}
	return exported;
};
