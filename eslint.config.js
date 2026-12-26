const js = require('@eslint/js');
const importPlugin = require('eslint-plugin-import');
const globals = require('globals');

const sharedRules = {
    // Match repository conventions from the previous .eslintrc.json configuration.
    indent: ['error', 4],
    'no-undef': 'off',
    'max-len': 'off',
    'no-var': 'off',
    'no-plusplus': 'off',
    'vars-on-top': 'off',
    'no-unused-vars': 'off',
    'max-lines-per-function': 'off',

    // Core style and correctness rules aligned with the previous Airbnb base preset.
    'array-callback-return': ['error', { allowImplicit: true }],
    'block-scoped-var': 'error',
    camelcase: ['error', { properties: 'never', ignoreDestructuring: false }],
    'class-methods-use-this': 'error',
    'comma-dangle': ['error', 'always-multiline'],
    'consistent-return': 'error',
    'dot-notation': ['error', { allowKeywords: true }],
    eqeqeq: ['error', 'always', { null: 'ignore' }],
    'func-names': 'warn',
    'guard-for-in': 'error',
    'key-spacing': ['error', { beforeColon: false, afterColon: true }],
    'keyword-spacing': ['error', { before: true, after: true }],
    'linebreak-style': ['error', 'unix'],
    'new-cap': ['error', { newIsCap: true, capIsNew: false }],
    'no-alert': 'warn',
    'no-bitwise': 'error',
    'no-console': 'warn',
    'no-continue': 'error',
    'no-extend-native': 'error',
    'no-global-assign': 'error',
    'no-lonely-if': 'error',
    'no-loop-func': 'error',
    'no-multi-assign': 'error',
    'no-negated-condition': 'off',
    'no-nested-ternary': 'error',
    'no-param-reassign': ['error', { props: false }],
    'no-redeclare': 'error',
    'no-restricted-globals': ['error', 'isFinite', 'isNaN'],
    'no-restricted-syntax': [
        'error',
        'ForInStatement',
        'LabeledStatement',
        'WithStatement',
    ],
    'no-return-assign': ['error', 'always'],
    'no-self-compare': 'error',
    'no-sequences': 'error',
    'no-shadow': 'error',
    'no-throw-literal': 'error',
    'no-underscore-dangle': ['error', { allowAfterThis: false }],
    'no-unused-expressions': 'error',
    'no-use-before-define': ['error', { functions: true, classes: true, variables: true }],
    'object-shorthand': ['error', 'always', { ignoreConstructors: false, avoidQuotes: true }],
    'prefer-const': ['error', { destructuring: 'any', ignoreReadBeforeAssign: true }],
    'prefer-template': 'error',
    quotes: ['error', 'single', { avoidEscape: true }],
    radix: 'error',
    semi: ['error', 'always'],
    'space-before-blocks': 'error',
    'space-infix-ops': 'error',

    // Import rules compatible with ESLint 9 via eslint-plugin-import.
    'import/extensions': [
        'error',
        'ignorePackages',
        {
            js: 'never',
            mjs: 'never',
            jsx: 'never',
        },
    ],
    'import/first': 'error',
    'import/named': 'error',
    'import/no-cycle': ['error', { maxDepth: '∞' }],
    'import/no-named-as-default': 'error',
    'import/no-named-as-default-member': 'error',
    'import/no-unresolved': ['error', { commonjs: true, caseSensitive: true }],
    'import/prefer-default-export': 'error',
};

module.exports = [
    {
        name: 'circuitverse/ignores',
        ignores: [
            'public/js/**/*.min.js',
            'public/js/plugins/**/*.js',
            'public/bootstrap-*/**',
            'public/external/**',
            'public/packs/**',
            'app/assets/builds/**',
            'simulator/vendor/**',
            'cv-frontend-vue/**',
            'vendor/**',
            'node_modules/**',
            'docs/**',
            'apidoc/**',
            'tmp/**',
            'coverage/**',
            'out/**',
        ],
    },
    js.configs.recommended,
    {
        name: 'circuitverse/base',
        files: ['**/*.js', '**/*.mjs'],
        plugins: {
            import: importPlugin,
        },
        languageOptions: {
            ecmaVersion: 'latest',
            sourceType: 'module',
            globals: {
                ...globals.browser,
                ...globals.es2022,
                ...globals.jquery,
            },
        },
        settings: {
            'import/resolver': {
                node: {
                    extensions: ['.mjs', '.js', '.json'],
                },
            },
        },
        rules: sharedRules,
    },
    {
        name: 'circuitverse/simulator-specs',
        files: ['simulator/spec/**/*.spec.js'],
        languageOptions: {
            globals: {
                ...globals.jest,
                ...globals.node,
            },
        },
    },
    {
        name: 'circuitverse/node-configs',
        files: ['*.config.js'],
        languageOptions: {
            sourceType: 'commonjs',
            globals: {
                ...globals.node,
            },
        },
        rules: {
            'import/no-cycle': 'off',
            'import/prefer-default-export': 'off',
        },
    },
    {
        name: 'circuitverse/jest-setup',
        files: ['jest.setup.js'],
        languageOptions: {
            sourceType: 'module',
            globals: {
                ...globals.browser,
                ...globals.jest,
                ...globals.node,
            },
        },
        rules: {
            'import/first': 'off',
        },
    },
];
