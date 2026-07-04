console.log("SUPERPOWERS UI: Script Loaded Successfully");

const powersData = [
    { id: 'speed', label: 'Speed Force', hint: 'Passively Active' },
    { id: 'fly', label: 'Flight Mode', hint: 'W / SPACE / L-CTRL' },
    { id: 'thunder', label: 'Thunder God', hint: 'Press X to strike while Aiming' },
    { id: 'lasers', label: 'Laser Eyes', hint: 'Hold X to shoot' },
    { id: 'water', label: 'Hydro King', hint: 'Hold E from Hand' },
    { id: 'pyro', label: 'Human Torch', hint: 'Walk trail / X Fireball' },
    { id: 'undead', label: 'Necromancy', hint: 'Passive Resurrection' },
    { id: 'blackhole', label: 'Gravity Well', hint: 'Facing point suction' },
    { id: 'freeze', label: 'Time Stop', hint: 'Freeze peds/cars' },
    { id: 'telek', label: 'Telekinesis', hint: 'Hold E to grab & throw' },
    { id: 'ghost', label: 'Ghost Mode', hint: 'Complete Invisibility' },
    { id: 'meteor', label: 'Meteor Strike', hint: 'X to drop Meteor' },
    { id: 'shield', label: 'Force Field', hint: 'Bullet/Phys Shield' },
    { id: 'magneto', label: 'Magneto Mode', hint: 'Rip metal apart' },
    { id: 'titan', label: 'Titan Mode', hint: 'Cycle Normal/Giant/Ant' },
    { id: 'earth', label: 'Earth Bending', hint: 'E to Rip & Launch Rock' },
    { id: 'pulse', label: 'Gravity Pulse', hint: 'X for 360 Shockwave' },
    { id: 'invincible', label: 'Invincibility', hint: 'Never Die' },
    { id: 'hulk', label: 'Hulk Mode', hint: 'Jump / CAPS Hulk Smash' },
    { id: 'fireman', label: 'Fireman', hint: 'Body full of flames' },
    { id: 'autokiller', label: 'Auto Killer AI', hint: 'Auto-targets & kills NPCs' },
    { id: 'bodyguard', label: 'Bikini Bodyguards', hint: '10 Bikini Guards protect you' }
];

let currentPowers = {};

window.addEventListener('message', (event) => {
    const container = document.getElementById('container');

    if (event.data.type === 'show') {
        currentPowers = event.data.powers;
        container.style.display = 'flex';
        renderPowers();
        updateCrosshair();
    } else if (event.data.type === 'hide') {
        container.style.display = 'none';
        updateCrosshair();
    } else if (event.data.type === 'sync') {
        currentPowers = event.data.powers;
        updateCrosshair();
    }
});

function updateCrosshair() {
    const crosshair = document.getElementById('crosshair');
    const targetingPowers = ['thunder', 'lasers', 'water', 'pyro', 'meteor', 'earth'];

    let shouldShow = false;
    targetingPowers.forEach(power => {
        if (currentPowers[power]) shouldShow = true;
    });

    crosshair.style.display = shouldShow ? 'block' : 'none';
}

function renderPowers() {
    const list = document.getElementById('power-list');
    list.innerHTML = '';

    powersData.forEach(power => {
        let isActive = currentPowers[power.id];
        // Special case for titan which uses a string cycle
        if (power.id === 'titan' && isActive === 'normal') isActive = false;

        const item = document.createElement('div');
        item.className = `power-item ${isActive ? 'active' : ''}`;
        item.innerHTML = `
            <div class="power-info">
                <h3>${power.label}</h3>
                <span class="hint">${power.hint}</span>
            </div>
            <div class="toggle"></div>
        `;

        item.onclick = () => {
            togglePower(power.id);
        };

        list.appendChild(item);
    });
}

function togglePower(powerId) {
    fetch(`https://${GetParentResourceName()}/togglePower`, {
        method: 'POST',
        body: JSON.stringify({ id: powerId })
    });
}

document.onkeyup = (data) => {
    if (data.key === 'Escape') {
        fetch(`https://${GetParentResourceName()}/close`, {
            method: 'POST'
        });
    }
};
