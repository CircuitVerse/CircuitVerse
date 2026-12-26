/**
 * @jest-environment jsdom
 */

import {
    showTourGuide,
    touchTour,
    tour,
    tutorialWrapper,
} from '../src/tutorials';

const VALID_SIDES = ['top', 'right', 'bottom', 'left'];

// jsdom bundled with Jest 29 does not define DOMRect, which driver.js v1 uses for geometry.
if (typeof global.DOMRect === 'undefined') {
    global.DOMRect = class DOMRect {
        constructor(x = 0, y = 0, width = 0, height = 0) {
            this.x = x;
            this.y = y;
            this.width = width;
            this.height = height;
            this.top = y;
            this.left = x;
            this.right = x + width;
            this.bottom = y + height;
        }
    };
}

describe('Simulator tutorial tour (driver.js v1)', () => {
    beforeEach(() => {
        localStorage.clear();
        document.body.innerHTML = `
            <div class="draggable-panel"><button class="maximize"></button></div>
            <div id="guide_1" class="panelHeader"></div>
            <div class="guide_2"></div>
            <div class="quick-btn"></div>
            <div id="tabsBar"></div>
            <div class="timing-diagram-panel"></div>
            <div class="testbench-manual-panel"></div>
            <div class="fa-bug"></div>
            <div class="tour-help"></div>
            <div id="touchMenu"></div>
            <div id="liveMenu"></div>
            <div id="smallNavbarMenu-btn"></div>
            <div class="icon"></div>
        `;
    });

    test.each([
        ['tour', tour],
        ['touchTour', touchTour],
    ])('%s steps use valid driver.js v1 schema', (_name, steps) => {
        expect(steps.length).toBeGreaterThan(0);
        steps.forEach((step) => {
            expect(step.element).toBeTruthy();
            expect(step.className).toBeUndefined();
            expect(step.popover).toBeDefined();
            expect(step.popover.position).toBeUndefined();
            expect(step.popover.className).toBeUndefined();
            expect(step.popover.offset).toBeUndefined();
            expect(VALID_SIDES).toContain(step.popover.side);
            expect(step.popover.title).toBeTruthy();
            expect(step.popover.description).toBeTruthy();
        });
    });

    test('showTourGuide uses desktop tour on wide screens and sets localStorage', () => {
        Object.defineProperty(window.screen, 'width', { configurable: true, value: 1280 });
        expect(() => showTourGuide()).not.toThrow();
        expect(localStorage.getItem('tutorials_tour_done')).toBe('true');
        const titleEl = document.querySelector('.driver-popover-title');
        expect(titleEl).not.toBeNull();
        expect(titleEl.textContent).toBe(tour[0].popover.title);
    });

    test('showTourGuide uses touchTour on narrow screens', () => {
        Object.defineProperty(window.screen, 'width', { configurable: true, value: 768 });
        expect(() => showTourGuide()).not.toThrow();
        expect(localStorage.getItem('tutorials_tour_done')).toBe('true');
        const titleEl = document.querySelector('.driver-popover-title');
        expect(titleEl).not.toBeNull();
        expect(titleEl.textContent).toBe(touchTour[0].popover.title);
    });

    test('tutorialWrapper highlights #guide_1 and cleans up on icon click', () => {
        localStorage.setItem('tutorials', 'next');
        tutorialWrapper();
        $('.panelHeader').trigger('click');
        expect(localStorage.getItem('tutorials')).toBe('done');
        const titleEl = document.querySelector('.driver-popover-title');
        expect(titleEl).not.toBeNull();
        expect(titleEl.textContent).toBe('Here are the elements');
        const navButtons = document.querySelectorAll('.driver-popover-navigation-btns button');
        navButtons.forEach((btn) => {
            expect(btn.style.display).toBe('none');
        });
        expect(document.querySelector('.driver-popover-footer').style.display).toBe('none');

        $('.icon').trigger('click');
        expect(document.querySelector('.driver-popover')).toBeNull();
    });
});
