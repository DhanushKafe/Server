const container = document.getElementById('portal-container');
const btnClose = document.getElementById('portal-close');

// Listen for NUI Messages from Client
window.addEventListener('message', (event) => {
    const data = event.data;

    if (data.action === "open") {
        container.classList.remove('hidden');
    } else if (data.action === "close") {
        container.classList.add('hidden');
    }
});

// Close Portal function
function closePortal() {
    container.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/close`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
}

// Close Click Event
btnClose.addEventListener('click', closePortal);

// ESC Key Event
window.addEventListener('keyup', (event) => {
    if (event.key === 'Escape') {
        closePortal();
    }
});

// Tab Switching Logic
const navItems = document.querySelectorAll('.nav-item');
const tabPanes = document.querySelectorAll('.tab-pane');

navItems.forEach(item => {
    item.addEventListener('click', () => {
        const targetTab = item.getAttribute('data-tab');

        // Remove active class from nav
        navItems.forEach(nav => nav.classList.remove('active'));
        item.classList.add('active');

        // Toggle active pane
        tabPanes.forEach(pane => {
            if (pane.id === targetTab) {
                pane.classList.add('active');
            } else {
                pane.classList.remove('active');
            }
        });
    });
});

// DASHBOARD: Cash Options
const cashButtons = document.querySelectorAll('.btn-cash');
cashButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        const amount = btn.getAttribute('data-amount');
        giveCash(amount);
    });
});

document.getElementById('btn-custom-cash').addEventListener('click', () => {
    const input = document.getElementById('custom-cash-input');
    const amount = parseInt(input.value);
    if (amount > 0) {
        giveCash(amount);
        input.value = '';
    }
});

function giveCash(amount) {
    fetch(`https://${GetParentResourceName()}/giveCash`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ amount: amount })
    });
}

// DASHBOARD: Time Sync
document.getElementById('btn-set-time').addEventListener('click', () => {
    const hourInput = document.getElementById('time-hour');
    const minuteInput = document.getElementById('time-minute');
    const hour = parseInt(hourInput.value);
    const minute = parseInt(minuteInput.value);

    if (!isNaN(hour) && !isNaN(minute) && hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
        runCommand(`time ${hour} ${minute}`);
    }
});

document.getElementById('btn-freeze-time').addEventListener('click', () => {
    runCommand('freezetime');
});

// DASHBOARD: Weather Sync
document.getElementById('btn-set-weather').addEventListener('click', () => {
    const select = document.getElementById('weather-select');
    runCommand(`weather ${select.value}`);
});

document.getElementById('btn-freeze-weather').addEventListener('click', () => {
    runCommand('freezeweather');
});

// DASHBOARD: Weapons Spawner
document.querySelectorAll('.btn-weapon').forEach(btn => {
    btn.addEventListener('click', () => {
        const weapon = btn.getAttribute('data-weapon');
        fetch(`https://${GetParentResourceName()}/giveWeapon`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ weapon: weapon })
        });
    });
});

document.getElementById('btn-clear-weapons').addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/clearWeapons`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

// DASHBOARD: Vehicle Modifiers
document.getElementById('btn-veh-repair').addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/repairVehicle`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

document.getElementById('btn-veh-upgrade').addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/upgradeVehicle`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

document.getElementById('btn-veh-delete').addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/deleteVehicle`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

// SUPERPOWERS: Toggle Powers
const powerButtons = document.querySelectorAll('.btn-power');
powerButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        const cmd = btn.getAttribute('data-cmd');
        
        // Don't toggle active class on menu utilities
        if (!btn.classList.contains('btn-menu')) {
            btn.classList.toggle('active');
        }
        
        runCommand(cmd);
    });
});

// ADDONS: Run Gameplay Addons
const addonButtons = document.querySelectorAll('.btn-run');
addonButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        const cmd = btn.getAttribute('data-cmd');
        runCommand(cmd);
    });
});

// ADDONS: Teleport Presets
document.getElementById('btn-tp-waypoint').addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/teleportWaypoint`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

document.querySelectorAll('.btn-tp-preset').forEach(btn => {
    btn.addEventListener('click', () => {
        const preset = btn.getAttribute('data-preset');
        fetch(`https://${GetParentResourceName()}/teleportPreset`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ preset: preset })
        });
    });
});

// ADDONS: Traffic Density Slider
const trafficSlider = document.getElementById('traffic-density-slider');
const trafficVal = document.getElementById('traffic-density-val');
if (trafficSlider) {
    trafficSlider.addEventListener('input', () => {
        const val = trafficSlider.value;
        trafficVal.innerText = `${val}%`;
        fetch(`https://${GetParentResourceName()}/setTrafficDensity`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ value: parseInt(val) })
        });
    });
}

// VEHICLES: Spawn Addon Vehicles
const spawnVehButtons = document.querySelectorAll('.btn-spawn-veh');
spawnVehButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        const card = btn.closest('.veh-card');
        const model = card.getAttribute('data-model');
        
        fetch(`https://${GetParentResourceName()}/spawnVehicle`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ model: model })
        });
    });
});

// JOBS: Set Job
document.querySelectorAll('.btn-set-job').forEach(btn => {
    btn.addEventListener('click', () => {
        const job = btn.getAttribute('data-job');
        const grade = parseInt(btn.getAttribute('data-grade'));
        
        fetch(`https://${GetParentResourceName()}/setJob`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ job: job, grade: grade })
        });
    });
});

// Generic helper to run a command via game client
function runCommand(commandString) {
    fetch(`https://${GetParentResourceName()}/runCommand`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ cmd: commandString })
    });
}
