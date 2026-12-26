import { driver } from 'driver.js';

export const tour = [
    {
        element: '#guide_1',
        popover: {
            title: 'Circuit Elements panel',
            description: 'This is where you can find all the circuit elements that are offered to build amazing circuits.',
            side: 'right',
        },
    },
    {
        element: '.guide_2',
        popover: {
            title: 'Properties Panel',
            description: 'This panel lets you change element properties as they are selected. When no elements are selected, the panel displays project properties.',
            side: 'left',
        },
    },
    {
        element: '.quick-btn',
        popover: {
            title: 'Quick Access Panel',
            description: 'This movable panel offers to perform some actions like Save Online, Open, Download quickly. Hover over the icons and see for yourself',
            side: 'bottom',
        },
    },
    {
        element: '#tabsBar',
        popover: {
            title: 'Circuit Tabs',
            description: 'This section displays all the circuits you have in your project. You can easily add and delete circuits.',
            side: 'bottom',
        },
    },
    {
        element: '.timing-diagram-panel',
        popover: {
            title: 'Timing Diagram Panel (Waveform)',
            description: 'This panel displays the waveform created by circuits and can be used for resolving race conditions and debugging circuits.',
            side: 'bottom',
        },
    },
    {
        element: '.testbench-manual-panel',
        popover: {
            title: 'Test Bench Panel',
            description: 'This panel helps you test your circuit correctness by observing how your circuit responds under different test cases, ensuring a thorough and effective validation process.',
            side: 'right',
        },
    },
    {
        element: '.fa-bug',
        popover: {
            popoverClass: 'bug-guide',
            title: 'Report System',
            description: 'You can report any issues/bugs you face through this issue reporting button there and then quickly.',
            side: 'left',
        },
    },
    {
        element: '.tour-help',
        popover: {
            popoverClass: 'tourHelpStep',
            title: 'Restart tutorial anytime',
            description: 'You can restart this tutorial anytime by clicking on "Tutorial Guide" under this dropdown.',
            side: 'right',
        },
    },
];

export const touchTour = [
    {
        element: '#touchMenu',
        popover: {
            title: 'Menu Buttons',
            description: 'This are the button help you to access the following tools 1.CircuitElement 2.PropertiesPanel 3.TimeDiagram 4.QuickMenu',
            side: 'left',
        },
    },
    {
        element: '#liveMenu',
        popover: {
            title: 'Quick Tools',
            description: 'This are Quick Tools 1.Fit to screen 2.Delete 3.Undo',
            side: 'bottom',
        },
    },
    {
        element: '#tabsBar',
        popover: {
            title: 'Circuit Tabs',
            description: 'This section displays all the circuits you have in your project. You can easily add and delete circuits.',
            side: 'bottom',
        },
    },
    {
        element: '#smallNavbarMenu-btn',
        popover: {
            title: 'Navmenu Button',
            description: 'This button is use to access Navmenu',
            side: 'left',
        },
    },
];

export const tutorialWrapper = () => {
    const panelHighlight = driver();
    $('.panelHeader').one('click', () => {
        if (localStorage.tutorials === 'next') {
            panelHighlight.highlight({
                element: '#guide_1',
                popover: {
                    title: 'Here are the elements',
                    description: 'Select any element by clicking on it & then click anywhere on the grid to place the element.',
                    side: 'right',
                    showButtons: [],
                },
            });
            localStorage.setItem('tutorials', 'done');
        }
    });
    $('.icon').on('click', () => {
        panelHighlight.destroy();
    });
};

const animatedTourDriver = driver({
    animate: true,
    overlayOpacity: 0.8,
    stagePadding: 5,
    showButtons: ['next', 'previous', 'close'],
});

export function showTourGuide() {
    $('.draggable-panel .maximize').trigger('click');
    if (window.screen.width > 1000) {
        animatedTourDriver.setSteps(tour);
    } else {
        animatedTourDriver.setSteps(touchTour);
    }
    animatedTourDriver.drive();
    localStorage.setItem('tutorials_tour_done', 'true');
}

export default showTourGuide;
