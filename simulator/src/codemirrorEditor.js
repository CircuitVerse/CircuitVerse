import { Compartment, EditorState } from '@codemirror/state';
import {
    EditorView,
    drawSelection,
    highlightActiveLine,
    highlightActiveLineGutter,
    keymap,
    lineNumbers,
} from '@codemirror/view';
import {
    defaultKeymap,
    history,
    historyKeymap,
    indentWithTab,
} from '@codemirror/commands';
import {
    HighlightStyle,
    StreamLanguage,
    bracketMatching,
    defaultHighlightStyle,
    indentOnInput,
    indentUnit,
    syntaxHighlighting,
} from '@codemirror/language';
import {
    autocompletion,
    closeBrackets,
    closeBracketsKeymap,
    completeAnyWord,
    completionKeymap,
    startCompletion,
} from '@codemirror/autocomplete';
import { verilog } from '@codemirror/legacy-modes/mode/verilog';
import { tags } from '@lezer/highlight';

const THEME_PALETTES = {
    solarized: {
        dark: false,
        background: '#fdf6e3',
        foreground: '#657b83',
        gutterBackground: '#eee8d5',
        gutterForeground: '#93a1a1',
        activeLine: '#eee8d5',
        selection: '#e5dfc9',
        caret: '#657b83',
        comment: '#93a1a1',
        keyword: '#859900',
        string: '#2aa198',
        number: '#d33682',
        operator: '#657b83',
        variable: '#268bd2',
        type: '#b58900',
        meta: '#cb4b16',
    },
    elegant: {
        dark: false,
        background: '#ffffff',
        foreground: '#000000',
        gutterBackground: '#f7f7f7',
        gutterForeground: '#999999',
        activeLine: '#f3f3f3',
        selection: '#d7d4f0',
        caret: '#000000',
        comment: '#888866',
        keyword: '#770088',
        string: '#aa2222',
        number: '#6666aa',
        operator: '#333333',
        variable: '#000000',
        type: '#0055aa',
        meta: '#333333',
    },
    neat: {
        dark: false,
        background: '#ffffff',
        foreground: '#000000',
        gutterBackground: '#f5f5f5',
        gutterForeground: '#999999',
        activeLine: '#f2f2f2',
        selection: '#d7d4f0',
        caret: '#000000',
        comment: '#aa8866',
        keyword: '#0000ff',
        string: '#aa2222',
        number: '#33aa33',
        operator: '#000000',
        variable: '#000000',
        type: '#000088',
        meta: '#008800',
    },
    idea: {
        dark: false,
        background: '#ffffff',
        foreground: '#000000',
        gutterBackground: '#f0f0f0',
        gutterForeground: '#999999',
        activeLine: '#fffae3',
        selection: '#a6d2ff',
        caret: '#000000',
        comment: '#808080',
        keyword: '#000080',
        string: '#008000',
        number: '#0000ff',
        operator: '#000000',
        variable: '#000000',
        type: '#000080',
        meta: '#808000',
    },
    neo: {
        dark: false,
        background: '#ffffff',
        foreground: '#2e383c',
        gutterBackground: '#ffffff',
        gutterForeground: '#b8c4c8',
        activeLine: '#f5f7f8',
        selection: '#d9e3e8',
        caret: '#2e383c',
        comment: '#75787b',
        keyword: '#1d75b3',
        string: '#b35e14',
        number: '#75438a',
        operator: '#2e383c',
        variable: '#2e383c',
        type: '#047d65',
        meta: '#b35e14',
    },
    blackboard: {
        dark: true,
        background: '#0c1021',
        foreground: '#f8f8f8',
        gutterBackground: '#0c1021',
        gutterForeground: '#888888',
        activeLine: '#253b76',
        selection: '#253b76',
        caret: '#ffffff',
        comment: '#aeaeae',
        keyword: '#fbde2d',
        string: '#61ce3c',
        number: '#d8fa3c',
        operator: '#f8f8f8',
        variable: '#f8f8f8',
        type: '#8da6ce',
        meta: '#d8fa3c',
    },
    cobalt: {
        dark: true,
        background: '#002240',
        foreground: '#ffffff',
        gutterBackground: '#002240',
        gutterForeground: '#8da6ce',
        activeLine: '#003360',
        selection: '#b36539',
        caret: '#ffffff',
        comment: '#0088ff',
        keyword: '#ffee80',
        string: '#3ad900',
        number: '#ff80e1',
        operator: '#ffffff',
        variable: '#9effff',
        type: '#80ffbb',
        meta: '#ff9d00',
    },
    night: {
        dark: true,
        background: '#0a001f',
        foreground: '#f8f8f8',
        gutterBackground: '#0a001f',
        gutterForeground: '#888888',
        activeLine: '#1a0a38',
        selection: '#4470a8',
        caret: '#f8f8f8',
        comment: '#8900d1',
        keyword: '#599eff',
        string: '#37f14a',
        number: '#ffd500',
        operator: '#f8f8f8',
        variable: '#f8f8f8',
        type: '#00c8ff',
        meta: '#ff9d00',
    },
    'the-matrix': {
        dark: true,
        background: '#000000',
        foreground: '#00ff00',
        gutterBackground: '#060606',
        gutterForeground: '#008800',
        activeLine: '#002200',
        selection: '#005500',
        caret: '#00ff00',
        comment: '#397c39',
        keyword: '#0088ff',
        string: '#00cc00',
        number: '#ffb94f',
        operator: '#00ff00',
        variable: '#55ff55',
        type: '#00ccaa',
        meta: '#ffb94f',
    },
    midnight: {
        dark: true,
        background: '#0f192a',
        foreground: '#d1edff',
        gutterBackground: '#0f192a',
        gutterForeground: '#68829e',
        activeLine: '#253e5a',
        selection: '#253e5a',
        caret: '#f8f8f0',
        comment: '#428bdd',
        keyword: '#b43d3d',
        string: '#1dc116',
        number: '#d1edff',
        operator: '#d1edff',
        variable: '#ffaa3e',
        type: '#8da6ce',
        meta: '#ffaa3e',
    },
    monokai: {
        dark: true,
        background: '#272822',
        foreground: '#f8f8f2',
        gutterBackground: '#272822',
        gutterForeground: '#90908a',
        activeLine: '#3e3d32',
        selection: '#49483e',
        caret: '#f8f8f0',
        comment: '#75715e',
        keyword: '#f92672',
        string: '#e6db74',
        number: '#ae81ff',
        operator: '#f8f8f2',
        variable: '#f8f8f2',
        type: '#66d9ef',
        meta: '#a6e22e',
    },
};

const defaultEditorTheme = EditorView.theme({
    '&': {
        backgroundColor: '#ffffff',
        color: '#000000',
        fontSize: '13px',
    },
    '.cm-scroller': {
        overflow: 'auto',
        fontFamily: 'monospace',
    },
});

function buildThemeExtension(palette) {
    const editorTheme = EditorView.theme({
        '&': {
            backgroundColor: palette.background,
            color: palette.foreground,
            fontSize: '13px',
        },
        '.cm-scroller': {
            overflow: 'auto',
            fontFamily: 'monospace',
        },
        '.cm-content': {
            caretColor: palette.caret,
        },
        '.cm-cursor, .cm-dropCursor': {
            borderLeftColor: palette.caret,
        },
        '&.cm-focused .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection': {
            backgroundColor: palette.selection,
        },
        '.cm-activeLine': {
            backgroundColor: palette.activeLine,
        },
        '.cm-gutters': {
            backgroundColor: palette.gutterBackground,
            color: palette.gutterForeground,
            border: 'none',
        },
        '.cm-activeLineGutter': {
            backgroundColor: palette.activeLine,
        },
    }, { dark: palette.dark });

    const highlightStyle = HighlightStyle.define([
        { tag: tags.comment, color: palette.comment },
        { tag: [tags.keyword, tags.controlKeyword, tags.definitionKeyword], color: palette.keyword },
        { tag: tags.string, color: palette.string },
        { tag: [tags.number, tags.bool, tags.atom], color: palette.number },
        { tag: tags.operator, color: palette.operator },
        { tag: [tags.variableName, tags.definition(tags.variableName)], color: palette.variable },
        { tag: tags.typeName, color: palette.type },
        { tag: tags.meta, color: palette.meta },
    ]);

    return [editorTheme, syntaxHighlighting(highlightStyle)];
}

export const SUPPORTED_VERILOG_THEMES = ['default', ...Object.keys(THEME_PALETTES)];

export function getVerilogThemeExtension(themeName) {
    const palette = Object.prototype.hasOwnProperty.call(THEME_PALETTES, themeName)
        ? THEME_PALETTES[themeName]
        : null;
    if (!palette) {
        return [defaultEditorTheme, syntaxHighlighting(defaultHighlightStyle, { fallback: true })];
    }
    return buildThemeExtension(palette);
}

/**
 * Create a CodeMirror 6 editor mounted after the provided textarea element.
 * Returns a small adapter preserving the legacy editor methods used by
 * Verilog2CV and Verilog export dialogs.
 *
 * @param {HTMLTextAreaElement} textarea - Host textarea element.
 * @param {Object} [options] - Optional configuration ({ theme, value }).
 * @return {Object} Editor adapter wrapping the CodeMirror 6 EditorView.
 */
export function createVerilogEditor(textarea, options = {}) {
    if (!textarea) {
        throw new Error('Cannot initialize CodeMirror editor without a textarea element');
    }

    const hostTextarea = textarea;
    const themeCompartment = new Compartment();
    const initialDoc = options.value !== undefined ? String(options.value) : (hostTextarea.value || '');
    const initialTheme = options.theme || 'default';

    const state = EditorState.create({
        doc: initialDoc,
        extensions: [
            lineNumbers(),
            highlightActiveLineGutter(),
            highlightActiveLine(),
            drawSelection(),
            history(),
            bracketMatching(),
            closeBrackets(),
            indentOnInput(),
            indentUnit.of('\t'),
            StreamLanguage.define(verilog),
            autocompletion({ override: [completeAnyWord] }),
            keymap.of([
                indentWithTab,
                ...closeBracketsKeymap,
                ...defaultKeymap,
                ...historyKeymap,
                ...completionKeymap,
                { key: 'Ctrl-Space', run: startCompletion },
            ]),
            themeCompartment.of(getVerilogThemeExtension(initialTheme)),
        ],
    });

    const view = new EditorView({ state });

    hostTextarea.style.display = 'none';
    if (hostTextarea.parentNode) {
        hostTextarea.parentNode.insertBefore(view.dom, hostTextarea.nextSibling);
    }

    return {
        view,
        dom: view.dom,
        getValue() {
            return view.state.doc.toString();
        },
        setValue(value) {
            const nextValue = value == null ? '' : String(value);
            view.dispatch({
                changes: { from: 0, to: view.state.doc.length, insert: nextValue },
            });
        },
        setOption(key, value) {
            if (key === 'theme') {
                view.dispatch({
                    effects: themeCompartment.reconfigure(getVerilogThemeExtension(value)),
                });
            }
        },
        refresh() {
            view.requestMeasure();
        },
        focus() {
            view.focus();
        },
        toTextArea() {
            hostTextarea.value = view.state.doc.toString();
            hostTextarea.style.display = '';
            view.destroy();
        },
    };
}
