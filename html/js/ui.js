// Shared bits for the vanta-core page: scaling, NUI calls, and safe text.

// Laid out for 1080p and zoomed to the real screen height
(function fit() {
    const ui = document.getElementById('ui');
    const apply = () => { ui.style.zoom = window.innerHeight / 1080; };
    window.addEventListener('resize', apply);
    apply();
})();

const IN_GAME = typeof window.GetParentResourceName === 'function';

async function fetchNui(name, data = {}) {
    if (!IN_GAME) return null;
    const resp = await fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data),
    });
    return resp.json();
}

// Text from other resources may contain simple formatting, but it can also contain text players typed.
// Keep a few harmless tags and drop everything else (no attributes, no images, no scripts), so a message
// can't load things from other servers or break the page.
const ALLOWED_TAGS = new Set(['B', 'STRONG', 'I', 'EM', 'U', 'BR', 'SMALL', 'SPAN']);
function safeHtml(input) {
    const template = document.createElement('template');
    template.innerHTML = String(input ?? '');
    const clean = (node) => {
        for (const child of [...node.childNodes]) {
            if (child.nodeType === Node.ELEMENT_NODE) {
                if (!ALLOWED_TAGS.has(child.tagName)) {
                    child.replaceWith(document.createTextNode(child.textContent));
                    continue;
                }
                for (const attr of [...child.attributes]) child.removeAttribute(attr.name);
                clean(child);
            } else if (child.nodeType !== Node.TEXT_NODE) {
                child.remove();
            }
        }
    };
    clean(template.content);
    return template.innerHTML;
}

function setAccent(color) {
    if (typeof color === 'string' && /^#[0-9a-f]{3,8}$/i.test(color)) {
        document.documentElement.style.setProperty('--v-accent', color);
    }
}
