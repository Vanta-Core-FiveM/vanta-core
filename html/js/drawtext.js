// Interaction prompt ("press E"). exports['vanta-core']:DrawText(text, position) and friends send
// DRAW_TEXT / CHANGE_TEXT { data = { text, position } }, HIDE_TEXT and KEY_PRESSED.
// Text like "[E] - Open trunk" or "[E] Open trunk" gets the key drawn as a key cap.

const prompt = document.getElementById('prompt');
const promptBox = document.getElementById('promptBox');
const POSITIONS = new Set(['left', 'right', 'top', 'bottom']);
let hideTimer = null;

function renderPrompt(text) {
    const match = String(text ?? '').match(/^\s*\[([^\]]{1,12})\]\s*[-:]?\s*(.*)$/s);
    if (match) {
        promptBox.innerHTML = `<span class="v-kbd">${safeHtml(match[1])}</span><span class="v-prompt__text">${safeHtml(match[2])}</span>`;
    } else {
        promptBox.innerHTML = `<span class="v-prompt__text">${safeHtml(text)}</span>`;
    }
}

function showPrompt(data) {
    clearTimeout(hideTimer);
    prompt.dataset.position = POSITIONS.has(data?.position) ? data.position : 'left';
    renderPrompt(data?.text);
    promptBox.classList.remove('is-pressed');
    prompt.classList.remove('is-leaving');
    prompt.classList.add('is-on');
    // restart the rise-in animation
    promptBox.style.animation = 'none';
    void promptBox.offsetWidth;
    promptBox.style.animation = '';
}

function hidePrompt() {
    prompt.classList.add('is-leaving');
    clearTimeout(hideTimer);
    hideTimer = setTimeout(() => prompt.classList.remove('is-on', 'is-leaving'), 260);
}

window.addEventListener('message', (e) => {
    switch (e.data?.action) {
        case 'DRAW_TEXT':
        case 'CHANGE_TEXT':
            return showPrompt(e.data.data);
        case 'HIDE_TEXT':
            return hidePrompt();
        case 'KEY_PRESSED':
            return promptBox.classList.add('is-pressed');
    }
});

if (!IN_GAME) {
    window.addEventListener('load', () => showPrompt({ text: '[E] - Open trunk', position: 'left' }));
}
