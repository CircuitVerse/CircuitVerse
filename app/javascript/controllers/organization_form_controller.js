/* eslint-disable class-methods-use-this */
import { Controller } from '@hotwired/stimulus';

const MAX_LINKS = 5;

export default class extends Controller {
    connect() {
        this.listeners = [];
        this.setupCounters();
        this.setupLinks();
        this.setupLogo();
        this.setupDeleteModal();
    }

    disconnect() {
        this.listeners.forEach(({ element, eventName, handler }) => {
            element.removeEventListener(eventName, handler);
        });
        this.listeners = [];
    }

    listen(element, eventName, handler) {
        element.addEventListener(eventName, handler);
        this.listeners.push({ element, eventName, handler });
    }

    setupCounters() {
        this.bindCounter('organization_name', 'org-name-counter', 50);
        this.bindCounter('org-description-input', 'org-description-counter', 350);
        this.bindCounter('organization_location', 'org-location-counter', 50);
    }

    bindCounter(inputId, counterId, maxLen) {
        const el = document.getElementById(inputId);
        const counter = document.getElementById(counterId);
        if (!el || !counter) return;
        const update = () => {
            const remaining = maxLen - el.value.length;
            counter.textContent = `${remaining} characters remaining`;
            counter.classList.toggle('text-danger', remaining <= Math.floor(maxLen * 0.15));
        };
        update();
        this.listen(el, 'input', update);
    }

    setupLinks() {
        this.linksContainer = document.getElementById('organizations-links-container');
        this.addLinkBtn = document.getElementById('organizations-add-link-btn');
        if (!this.linksContainer || !this.addLinkBtn) return;

        const firstItem = this.linksContainer.querySelector('.organizations-link-item');
        if (firstItem) {
            this.linkTemplate = firstItem.cloneNode(true);
            const templateField = this.linkTemplate.querySelector('input');
            if (templateField) templateField.value = '';
        }

        this.listen(this.linksContainer, 'input', (e) => {
            if (e.target.tagName === 'INPUT' && e.target.type === 'url') {
                this.updateLinkIcon(e.target);
            }
        });

        this.listen(this.linksContainer, 'change', (e) => {
            if (e.target.tagName === 'INPUT' && e.target.type === 'url') {
                const value = e.target.value.trim();
                if (value && !/^https?:\/\//i.test(value)) {
                    e.target.value = `https://${value}`;
                }
            }
        });

        this.linksContainer.querySelectorAll('input[type="url"]').forEach((field) => {
            this.updateLinkIcon(field);
        });

        this.updateRemoveButtons();

        this.listen(this.addLinkBtn, 'click', () => {
            const items = this.linksContainer.querySelectorAll('.organizations-link-item');
            if (items.length < MAX_LINKS && this.linkTemplate) {
                const newItem = this.linkTemplate.cloneNode(true);
                const field = newItem.querySelector('input');
                field.value = '';
                this.linksContainer.appendChild(newItem);
                this.updateRemoveButtons();
                this.updateLinkIcon(field);
            }
        });

        this.listen(this.linksContainer, 'click', (e) => {
            const removeBtn = e.target.closest('.organizations-remove-link-btn');
            if (removeBtn) {
                removeBtn.closest('.organizations-link-item').remove();
                this.updateRemoveButtons();
            }
        });
    }

    updateRemoveButtons() {
        const items = this.linksContainer.querySelectorAll('.organizations-link-item');
        items.forEach((item) => {
            const btn = item.querySelector('.organizations-remove-link-btn');
            if (btn) btn.style.display = 'block';
        });
        this.addLinkBtn.style.display = items.length >= MAX_LINKS ? 'none' : 'inline-block';
    }

    updateLinkIcon(field) {
        const item = field.closest('.organizations-link-item');
        const img = item.querySelector('.organizations-input-icon');
        if (!img) return;
        const logos = this.linksContainer.dataset;
        const urlString = field.value.trim();
        if (!urlString) {
            img.src = logos.logoDefault;
            return;
        }
        let hostname = '';
        try {
            const parsed = new URL(urlString.startsWith('http') ? urlString : `https://${urlString}`);
            hostname = parsed.hostname.toLowerCase().replace(/^www\./, '');
        } catch (e) {
            img.src = logos.logoDefault;
            return;
        }
        const providerLogos = {
            'github.com': logos.logoGithub,
            'twitter.com': logos.logoX,
            'x.com': logos.logoX,
            'facebook.com': logos.logoFacebook,
            'youtube.com': logos.logoYoutube,
            'youtu.be': logos.logoYoutube,
        };
        const isLinkedin = hostname === 'linkedin.com' || hostname.endsWith('.linkedin.com');
        img.src = isLinkedin ? logos.logoLinkedin : (providerLogos[hostname] || logos.logoDefault);
    }

    setupLogo() {
        const zone = document.getElementById('organization-upload-zone');
        const input = document.getElementById('organization_logo');
        const errorEl = document.getElementById('organization-upload-error');

        const showLogoError = (file) => {
            input.value = '';
            if (!errorEl) return;
            const tooBig = file.size > 2 * 1024 * 1024;
            errorEl.textContent = tooBig
                ? (zone?.dataset.logoTooLarge || 'File is too large. Maximum size is 2 MB.')
                : (zone?.dataset.logoInvalidType || 'Invalid file type. Please upload a PNG, JPG, or SVG.');
            errorEl.classList.remove('d-none');
        };

        const clearLogoError = () => {
            if (errorEl) errorEl.classList.add('d-none');
        };

        const showPreview = (file) => {
            if (!file) return;

            const acceptedTypes = ['image/png', 'image/jpeg', 'image/svg+xml'];
            const maxBytes = 2 * 1024 * 1024;

            if (!acceptedTypes.includes(file.type) || file.size > maxBytes) {
                input.value = '';
                const preview = document.getElementById('organization-upload-preview');
                const previewBox = document.getElementById('organization-upload-preview-box');
                if (preview && previewBox) {
                    preview.removeAttribute('src');
                    previewBox.classList.add('d-none');
                    previewBox.classList.remove('d-flex');
                }
                showLogoError(file);
                return;
            }
            clearLogoError();

            const removeLogo = document.getElementById('organization_remove_logo');
            if (removeLogo) removeLogo.checked = false;

            const preview = document.getElementById('organization-upload-preview');
            const previewBox = document.getElementById('organization-upload-preview-box');
            if (preview && previewBox) {
                preview.src = URL.createObjectURL(file);
                previewBox.classList.remove('d-none');
                previewBox.classList.add('d-flex');
            }
        };

        if (input) {
            this.listen(input, 'change', function () {
                if (this.files && this.files[0]) showPreview(this.files[0]);
            });
        }

        if (zone) {
            ['dragover', 'dragenter'].forEach((evt) => {
                this.listen(zone, evt, (e) => {
                    e.preventDefault();
                    zone.classList.add('org-upload-zone--active');
                });
            });
            ['dragleave', 'drop'].forEach((evt) => {
                this.listen(zone, evt, () => {
                    zone.classList.remove('org-upload-zone--active');
                });
            });
            this.listen(zone, 'drop', (e) => {
                e.preventDefault();
                if (e.dataTransfer.files && e.dataTransfer.files[0]) {
                    input.files = e.dataTransfer.files;
                    showPreview(e.dataTransfer.files[0]);
                }
            });
        }
    }

    setupDeleteModal() {
        const deleteInput = document.getElementById('deleteOrgConfirmInput');
        const deleteBtn = document.getElementById('deleteOrgSubmitBtn');
        if (!deleteInput || !deleteBtn) return;

        const { orgName } = deleteInput.dataset;
        this.listen(deleteInput, 'input', function () {
            deleteBtn.disabled = this.value !== orgName;
        });

        const modalEl = document.getElementById('deleteOrgModal');
        if (modalEl) {
            this.listen(modalEl, 'show.bs.modal', () => {
                deleteInput.value = '';
                deleteBtn.disabled = true;
            });
        }
    }
}
