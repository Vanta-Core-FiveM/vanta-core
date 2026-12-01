// Notifications: VantaCore.Functions.Notify / exports['vanta-core']:Notify send
// { action = 'notify', text, caption?, type, length, icon? }. Styling comes from VantaCore.Config.Notify.

const DEFAULT_CONFIG = {
    NotificationStyling: { group: false, position: 'right', progress: true },
    VariantDefinitions: {
        success: { classes: 'success', icon: 'check' },
        primary: { classes: 'primary', icon: 'info' },
        warning: { classes: 'warning', icon: 'alert' },
        error: { classes: 'error', icon: 'x' },
        police: { classes: 'police', icon: 'shield' },
        ambulance: { classes: 'ambulance', icon: 'cross' },
    },
};

// Older configs and resources name Material Icons / Font Awesome icons; map them to ours.
const ICON_ALIASES = {
    check_circle: 'check', notifications: 'info', info: 'info', warning: 'alert', error: 'x',
    local_police: 'shield', 'fas fa-ambulance': 'cross', 'fa-solid fa-ambulance': 'cross',
    'fas fa-check': 'check', 'fas fa-info-circle': 'info', 'fas fa-exclamation-triangle': 'alert',
};
const TONE_CLASS = { success: 'success', primary: 'info', info: 'info', warning: 'warning', error: 'error', police: 'police', ambulance: 'ems', ems: 'ems' };

let notifyConfig = null;
async function loadConfig() {
    if (notifyConfig) return notifyConfig;
    try {
        notifyConfig = (await fetchNui('getNotifyConfig')) || DEFAULT_CONFIG;
    } catch (err) {
        console.error('vanta-core: could not load notification settings, using defaults', err);
        notifyConfig = DEFAULT_CONFIG;
    }
    setAccent(notifyConfig.Accent);
    const position = notifyConfig.NotificationStyling?.position || 'right';
    document.getElementById('toasts').dataset.position = position;
    return notifyConfig;
}

function resolveIcon(name, fallback) {
    if (name && VANTA_ICONS[name]) return name;
    if (name && ICON_ALIASES[name]) return ICON_ALIASES[name];
    return ICON_ALIASES[fallback] || (VANTA_ICONS[fallback] ? fallback : 'info');
}

const visible = new Map(); // grouping: "type|text" -> { el, count, timer }

function dismiss(el, key) {
    el.classList.add('is-leaving');
    setTimeout(() => el.remove(), 260);
    if (key) visible.delete(key);
}

async function notify(data) {
    const config = await loadConfig();
    const styling = config.NotificationStyling || {};
    const type = data.type || 'primary';
    const variant = (config.VariantDefinitions || {})[type] || (config.VariantDefinitions || {}).primary || DEFAULT_CONFIG.VariantDefinitions.primary;
    const duration = Number(data.length ?? 5000);
    const tone = TONE_CLASS[variant.classes] || TONE_CLASS[type] || 'info';
    const text = safeHtml(data.text);
    const caption = data.caption ? safeHtml(data.caption) : '';

    // Grouping: the same message again bumps a counter instead of stacking a copy
    const key = styling.group ? `${type}|${text}|${caption}` : null;
    if (key && visible.has(key)) {
        const entry = visible.get(key);
        entry.count += 1;
        entry.el.querySelector('.v-toast__count')?.remove();
        entry.el.insertAdjacentHTML('beforeend', `<span class="v-toast__count">${entry.count}</span>`);
        clearTimeout(entry.timer);
        if (duration > 0) entry.timer = setTimeout(() => dismiss(entry.el, key), duration);
        return;
    }

    const el = document.createElement('div');
    el.className = `v-toast v-toast--${tone}${caption ? '' : ' v-toast--single'}`;
    el.innerHTML = `
        <div class="v-toast__icon">${icon(resolveIcon(data.icon, variant.icon))}</div>
        <div><div class="v-toast__title">${text}</div>${caption ? `<div class="v-toast__body">${caption}</div>` : ''}</div>
        ${styling.progress !== false && duration > 0 ? `<div class="v-toast__timer" style="animation-duration:${duration}ms"></div>` : ''}`;
    document.getElementById('toasts').appendChild(el);

    const entry = { el, count: 1, timer: null };
    if (duration > 0) entry.timer = setTimeout(() => dismiss(el, key), duration);
    if (key) visible.set(key, entry);
}

window.addEventListener('message', (e) => {
    if (e.data && e.data.action === 'notify') notify(e.data);
});
window.addEventListener('load', loadConfig);

// Outside the game, show examples so the look can be checked in a browser
if (!IN_GAME) {
    document.body.style.background = 'linear-gradient(180deg, #0d1020, #1b1413)';
    window.addEventListener('load', () => {
        const samples = [
            { text: 'You received your paycheck of $250', type: 'success' },
            { text: '10-31 · Robbery in progress', caption: 'Fleeca Bank, Legion Square', type: 'police' },
            { text: "You don't have a lockpick", type: 'error' },
            { text: 'Patient down', caption: 'Unconscious person near Pillbox Hill', type: 'ambulance' },
            { text: 'Your fuel is <b>low</b><img src="https://example.com/x.png">', type: 'warning' },
        ];
        samples.forEach((s, i) => setTimeout(() => notify({ ...s, length: 60000 }), i * 250));
    });
}
