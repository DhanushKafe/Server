const container = document.getElementById('welcome-container');
const rentalContainer = document.getElementById('rental-container');
const timerContainer = document.getElementById('rental-timer-container');
const timerText = document.getElementById('timer-text');

const btnClaim = document.getElementById('btn-claim');
const btnSpawn = document.getElementById('btn-spawn');
const btnTeleport = document.getElementById('btn-teleport');
const btnClose = document.getElementById('btn-close');
const btnRentalClose = document.getElementById('btn-rental-close');

// Listen for NUI Messages from Client
window.addEventListener('message', (event) => {
    const data = event.data;

    if (data.action === "open") {
        container.classList.remove('hidden');
        
        if (data.claimed) {
            setButtonClaimed();
        } else {
            resetButtonClaim();
        }
    } else if (data.action === "openRental") {
        rentalContainer.classList.remove('hidden');
    } else if (data.action === "close") {
        container.classList.add('hidden');
        rentalContainer.classList.add('hidden');
    } else if (data.action === "setClaimed") {
        setButtonClaimed();
    } else if (data.action === "showTimer") {
        timerContainer.classList.remove('hidden');
    } else if (data.action === "hideTimer") {
        timerContainer.classList.add('hidden');
    } else if (data.action === "updateTimer") {
        timerText.innerText = data.time;
    }
});

function setButtonClaimed() {
    btnClaim.classList.add('btn-claimed');
    btnClaim.innerText = "Already Claimed";
    btnClaim.disabled = true;
}

function resetButtonClaim() {
    btnClaim.classList.remove('btn-claimed');
    btnClaim.innerText = "Claim Package";
    btnClaim.disabled = false;
}

// Close functions
function closeWelcome() {
    container.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/close`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
}

function closeRental() {
    rentalContainer.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/close`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
}

// Click Handlers
btnClose.addEventListener('click', closeWelcome);
btnRentalClose.addEventListener('click', closeRental);

btnClaim.addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/claimPack`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
});

btnSpawn.addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/spawnVehicle`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
});

btnTeleport.addEventListener('click', () => {
    fetch(`https://${GetParentResourceName()}/teleportCity`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
});

// Rent buttons interaction
document.querySelectorAll('.btn-rent').forEach(button => {
    button.addEventListener('click', () => {
        const vehicle = button.getAttribute('data-vehicle');
        const price = parseInt(button.getAttribute('data-price'));
        fetch(`https://${GetParentResourceName()}/rentVehicle`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ vehicle: vehicle, price: price })
        });
    });
});

// Close NUI on ESC key
window.addEventListener('keyup', (event) => {
    if (event.key === 'Escape') {
        closeWelcome();
        closeRental();
    }
});
