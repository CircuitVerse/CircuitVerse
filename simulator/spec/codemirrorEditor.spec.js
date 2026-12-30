/**
 * @jest-environment jsdom
 */

import {
    SUPPORTED_VERILOG_THEMES,
    createVerilogEditor,
    getVerilogThemeExtension,
} from '../src/codemirrorEditor';

describe('CodeMirror 6 Verilog editor adapter', () => {
    let container;
    let textarea;
    let editor;

    beforeEach(() => {
        container = document.createElement('div');
        container.className = 'code-window';
        textarea = document.createElement('textarea');
        textarea.id = 'test-verilog-textarea';
        textarea.value = 'module half_adder(input a, input b, output s, output c);';
        container.appendChild(textarea);
        document.body.appendChild(container);
    });

    afterEach(() => {
        if (editor) {
            editor.toTextArea();
            editor = null;
        }
        if (container && container.parentNode) {
            container.parentNode.removeChild(container);
        }
    });

    test('throws when initialized without a textarea element', () => {
        expect(() => createVerilogEditor(null)).toThrow(
            'Cannot initialize CodeMirror editor without a textarea element',
        );
    });

    test('mounts .cm-editor next to hidden textarea and initializes document value', () => {
        editor = createVerilogEditor(textarea);

        expect(textarea.style.display).toBe('none');
        expect(textarea.nextSibling).toBe(editor.dom);
        expect(editor.dom.classList.contains('cm-editor')).toBe(true);
        expect(container.querySelector('.cm-editor')).toBe(editor.dom);
        expect(editor.getValue()).toBe(textarea.value);
    });

    test('prefers explicit options.value over textarea.value', () => {
        editor = createVerilogEditor(textarea, { value: 'module override_mod(); endmodule' });

        expect(editor.getValue()).toBe('module override_mod(); endmodule');
    });

    test('setValue replaces document content and coerces null/undefined safely', () => {
        editor = createVerilogEditor(textarea, { value: 'initial' });

        editor.setValue('module test(output y);\n  assign y = 1;\nendmodule');
        expect(editor.getValue()).toBe('module test(output y);\n  assign y = 1;\nendmodule');

        editor.setValue(null);
        expect(editor.getValue()).toBe('');

        editor.setValue(undefined);
        expect(editor.getValue()).toBe('');
    });

    test('supports all 12 Verilog themes and falls back cleanly for unknown themes', () => {
        expect(SUPPORTED_VERILOG_THEMES).toEqual([
            'default',
            'solarized',
            'elegant',
            'neat',
            'idea',
            'neo',
            'blackboard',
            'cobalt',
            'night',
            'the-matrix',
            'midnight',
            'monokai',
        ]);

        editor = createVerilogEditor(textarea, { theme: 'default' });
        SUPPORTED_VERILOG_THEMES.forEach((themeName) => {
            expect(() => editor.setOption('theme', themeName)).not.toThrow();
            expect(Array.isArray(getVerilogThemeExtension(themeName))).toBe(true);
        });

        expect(() => editor.setOption('theme', 'nonexistent-theme')).not.toThrow();
        expect(() => editor.setOption('unknownOption', true)).not.toThrow();
        expect(editor.getValue()).toBe(textarea.value);
    });

    test('refresh and focus do not throw and toTextArea syncs value back and restores visibility', () => {
        editor = createVerilogEditor(textarea, { value: 'module a(); endmodule' });
        editor.setValue('module updated(); endmodule');

        expect(() => editor.refresh()).not.toThrow();
        expect(() => editor.focus()).not.toThrow();

        editor.toTextArea();
        expect(textarea.value).toBe('module updated(); endmodule');
        expect(textarea.style.display).toBe('');
        expect(container.querySelector('.cm-editor')).toBeNull();
        editor = null;
    });
});
