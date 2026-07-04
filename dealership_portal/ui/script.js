const showroomContainer = document.getElementById('showroom-container');
const vehicleList = document.getElementById('vehicle-list');
const rightEmpty = document.getElementById('right-empty');
const rightDetails = document.getElementById('right-details');

const detailBrand = document.getElementById('detail-brand');
const detailName = document.getElementById('detail-name');
const detailCategory = document.getElementById('detail-category');
const detailDesc = document.getElementById('detail-desc');
const detailPrice = document.getElementById('detail-price');

const valSpeed = document.getElementById('val-speed');
const fillSpeed = document.getElementById('fill-speed');
const valAccel = document.getElementById('val-accel');
const fillAccel = document.getElementById('fill-accel');
const valBrake = document.getElementById('val-brake');
const fillBrake = document.getElementById('fill-brake');
const badgeDrivetrain = document.getElementById('badge-drivetrain');

const btnTestDrive = document.getElementById('btn-testdrive');
const btnBuy = document.getElementById('btn-buy');
const btnCloseShowroom = document.getElementById('btn-close-showroom');

// Dealer Portal Elements
const dealerContainer = document.getElementById('dealer-container');
const btnCloseDealer = document.getElementById('btn-close-dealer');
const statsTotalSold = document.getElementById('stats-total-sold');
const statsTotalRevenue = document.getElementById('stats-total-revenue');
const spawnCarSelect = document.getElementById('spawn-car-select');
const btnSpawnShowroom = document.getElementById('btn-spawn-showroom');
const ledgerTbody = document.getElementById('ledger-tbody');
const dealerCatalogList = document.getElementById('dealer-catalog-list');

// Custom Sell Car Form Elements
const sellCustomerSelect = document.getElementById('sell-customer-select');
const sellVehicleSelect = document.getElementById('sell-vehicle-select');
const sellColorSelect = document.getElementById('sell-color-select');
const sellPriceInput = document.getElementById('sell-price-input');
const btnCancelSell = document.getElementById('btn-cancel-sell');
const btnSubmitSell = document.getElementById('btn-submit-sell');

// HR Employee Panel Elements
const navBtnEmployees = document.getElementById('nav-btn-employees');
const employeeTargetSelect = document.getElementById('employee-target-select');
const btnEmployeeHire = document.getElementById('btn-employee-hire');
const btnEmployeePromote = document.getElementById('btn-employee-promote');
const btnEmployeeFire = document.getElementById('btn-employee-fire');

// Customer Payment Agreement Overlay Elements
const paymentContainer = document.getElementById('payment-container');
const offerDealerName = document.getElementById('offer-dealer-name');
const offerVehicleDesc = document.getElementById('offer-vehicle-desc');
const offerPaintFinish = document.getElementById('offer-paint-finish');
const offerPriceAmount = document.getElementById('offer-price-amount');
const signatureInput = document.getElementById('signature-input');
const btnPaymentDecline = document.getElementById('btn-payment-decline');
const btnPaymentAccept = document.getElementById('btn-payment-accept');

// HUD Timer Elements
const testDriveHUD = document.getElementById('testdrive-hud');
const hudTimerSec = document.getElementById('hud-timer-sec');

let vehicleCatalog = [];
let selectedVehicle = null;
let activeShowroomCategory = "all";
let currentOffer = null; // Stores currently active invoice offer

// Listen for messages from Client script
window.addEventListener('message', (event) => {
    const data = event.data;

    if (data.action === "openShowroom") {
        vehicleCatalog = data.vehicles || [];
        showroomContainer.classList.remove('hidden');
        
        // Dynamically update Showroom Header Name
        document.querySelector('.window-header h2').innerText = data.label || "PDM Showroom";
        
        // Dynamically build category tabs based on vehicles present in catalog
        buildDynamicTabs();
        
        activeShowroomCategory = "all";
        renderShowroomList();
        resetDetails();
    } else if (data.action === "openDealer") {
        vehicleCatalog = data.vehicles || [];
        statsTotalSold.innerText = data.stats.totalSold || 0;
        statsTotalRevenue.innerText = `$${(data.stats.totalRevenue || 0).toLocaleString()}`;
        
        // Update Dealer Header Desk Name
        document.querySelector('.dealer-profile h3').innerText = data.label || "Dealer Desk";

        // Hide/show Employee HR Desk tab based on Boss status
        if (data.isBoss) {
            navBtnEmployees.classList.remove('hidden');
        } else {
            navBtnEmployees.classList.add('hidden');
        }

        // Populate Spawn Car select dropdown
        spawnCarSelect.innerHTML = "";
        vehicleCatalog.forEach(car => {
            const opt = document.createElement('option');
            opt.value = car.model;
            opt.innerText = `${car.brand} ${car.name}`;
            spawnCarSelect.appendChild(opt);
        });

        // Populate Sell Vehicle select dropdown
        sellVehicleSelect.innerHTML = "";
        vehicleCatalog.forEach(car => {
            const opt = document.createElement('option');
            opt.value = car.model;
            opt.innerText = `${car.brand} ${car.name} ($${car.price.toLocaleString()})`;
            sellVehicleSelect.appendChild(opt);
        });

        // Populate Colors dropdown
        sellColorSelect.innerHTML = "";
        const colorsList = data.colors || [];
        colorsList.forEach(color => {
            const opt = document.createElement('option');
            opt.value = color.id;
            opt.innerText = color.label;
            sellColorSelect.appendChild(opt);
        });

        // Load Ledger table rows
        renderLedgerTable(data.ledger || []);

        // Load pricing catalog
        renderDealerCatalog();

        dealerContainer.classList.remove('hidden');
    } else if (data.action === "openPaymentOffer") {
        currentOffer = data.offer;
        
        offerDealerName.innerText = currentOffer.dealerName;
        offerVehicleDesc.innerText = `${currentOffer.brand} ${currentOffer.name}`;
        offerPaintFinish.innerText = currentOffer.colorLabel;
        offerPriceAmount.innerText = `$${currentOffer.price.toLocaleString()}`;
        signatureInput.value = ""; // Reset signature
        
        paymentContainer.classList.remove('hidden');
    } else if (data.action === "updateTestDriveHUD") {
        if (data.visible) {
            hudTimerSec.innerText = `${data.seconds}s`;
            testDriveHUD.classList.remove('hidden');
        } else {
            testDriveHUD.classList.add('hidden');
        }
    } else if (data.action === "close") {
        closeAllNUI();
    }
});

// Dynamic Showroom Tabs Builder based on active catalog categories
function buildDynamicTabs() {
    const categories = ["all"];
    vehicleCatalog.forEach(car => {
        if (!categories.includes(car.category)) {
            categories.push(car.category);
        }
    });

    const tabsContainer = document.querySelector('.category-tabs');
    tabsContainer.innerHTML = "";
    
    categories.forEach(cat => {
        const btn = document.createElement('button');
        btn.className = "tab-btn";
        if (cat === "all") btn.classList.add('active');
        btn.dataset.cat = cat;

        // Capitalize category name for presentation UI
        const displayLabel = cat.charAt(0).toUpperCase() + cat.slice(1);
        btn.innerText = displayLabel;

        btn.addEventListener('click', () => {
            document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            activeShowroomCategory = cat;
            renderShowroomList();
            resetDetails();
        });

        tabsContainer.appendChild(btn);
    });
}

// Render Showroom Grid vehicles list
function renderShowroomList() {
    vehicleList.innerHTML = "";
    
    const filtered = vehicleCatalog.filter(car => {
        if (activeShowroomCategory === "all") return true;
        return car.category === activeShowroomCategory;
    });

    filtered.forEach(car => {
        const card = document.createElement('div');
        card.className = "vehicle-card";
        if (selectedVehicle && selectedVehicle.model === car.model) {
            card.classList.add('active');
        }

        card.innerHTML = `
            <div>
                <span class="card-brand">${car.brand}</span>
                <div class="card-name">${car.name}</div>
            </div>
            <span class="card-price">$${car.price.toLocaleString()}</span>
        `;

        card.addEventListener('click', () => {
            document.querySelectorAll('.vehicle-card').forEach(c => c.classList.remove('active'));
            card.classList.add('active');
            selectVehicle(car);
        });

        vehicleList.appendChild(card);
    });
}

// Select vehicle to inspect detailed specs
function selectVehicle(car) {
    selectedVehicle = car;
    rightEmpty.classList.add('hidden');
    rightDetails.classList.remove('hidden');

    detailBrand.innerText = car.brand;
    detailName.innerText = car.name;
    detailCategory.innerText = `${car.category} class`;
    detailDesc.innerText = car.description;
    detailPrice.innerText = `$${car.price.toLocaleString()}`;

    // Specs percent meters mapping
    valSpeed.innerText = `${car.specs.speed}%`;
    fillSpeed.style.width = `${car.specs.speed}%`;

    valAccel.innerText = `${car.specs.acceleration}%`;
    fillAccel.style.width = `${car.specs.acceleration}%`;

    valBrake.innerText = `${car.specs.braking}%`;
    fillBrake.style.width = `${car.specs.braking}%`;

    badgeDrivetrain.innerText = car.specs.drivetrain;
}

// Reset Showroom category tabs active class
function resetShowroomTabs() {
    document.querySelectorAll('.tab-btn').forEach(btn => {
        btn.classList.remove('active');
        if (btn.dataset.cat === activeShowroomCategory) {
            btn.classList.add('active');
        }
    });
}

// Reset right details state
function resetDetails() {
    selectedVehicle = null;
    rightEmpty.classList.remove('hidden');
    rightDetails.classList.add('hidden');
}

// Close Showroom NUI callback
function closeAllShowroom() {
    showroomContainer.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeShowroom`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
}

// Close Dealer NUI callback
function closeAllDealer() {
    dealerContainer.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeDealer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
}

// Close helper
function closeAllNUI() {
    showroomContainer.classList.add('hidden');
    dealerContainer.classList.add('hidden');
    paymentContainer.classList.add('hidden');
}

// Click listener Close triggers
btnCloseShowroom.addEventListener('click', closeAllShowroom);
btnCloseDealer.addEventListener('click', closeAllDealer);

// Test Drive trigger
btnTestDrive.addEventListener('click', () => {
    if (selectedVehicle) {
        showroomContainer.classList.add('hidden');
        fetch(`https://${GetParentResourceName()}/startTestDrive`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ model: selectedVehicle.model })
        });
    }
});

// Buy Vehicle trigger
btnBuy.addEventListener('click', () => {
    if (selectedVehicle) {
        fetch(`https://${GetParentResourceName()}/buyVehicle`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ model: selectedVehicle.model })
        });
        closeAllShowroom();
    }
});

// Fetch nearby players to populate target selector dropdowns
function scanNearbyPlayers(dropdownElement) {
    dropdownElement.innerHTML = `<option value="">Scanning for citizens nearby...</option>`;
    fetch(`https://${GetParentResourceName()}/getNearbyPlayers`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    })
    .then(resp => resp.json())
    .then(players => {
        dropdownElement.innerHTML = "";
        if (players.length === 0) {
            dropdownElement.innerHTML = `<option value="">No citizens detected in range (10m)</option>`;
            return;
        }
        players.forEach(p => {
            const opt = document.createElement('option');
            opt.value = p.id;
            opt.innerText = `${p.name} (ID: ${p.id})`;
            dropdownElement.appendChild(opt);
        });
    });
}

// Dealer panel navigation tab switches
document.querySelectorAll('.nav-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('.nav-btn').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        
        document.querySelectorAll('.content-panel').forEach(p => p.classList.add('hidden'));
        document.getElementById(`panel-${btn.dataset.panel}`).classList.remove('hidden');

        // Dynamically fetch nearby players if Sell or Employees panel opened
        if (btn.dataset.panel === "sell") {
            scanNearbyPlayers(sellCustomerSelect);
            updateSellPricePlaceholder();
        } else if (btn.dataset.panel === "employees") {
            scanNearbyPlayers(employeeTargetSelect);
        }
    });
});

// Sync negotiated price placeholder with selected car
sellVehicleSelect.addEventListener('change', updateSellPricePlaceholder);
function updateSellPricePlaceholder() {
    const selectedModel = sellVehicleSelect.value;
    const vehicle = vehicleCatalog.find(c => c.model === selectedModel);
    if (vehicle) {
        sellPriceInput.value = vehicle.price;
    }
}

// Submit custom sales offer to nearby customer
btnSubmitSell.addEventListener('click', () => {
    const customerId = sellCustomerSelect.value;
    const model = sellVehicleSelect.value;
    const colorId = sellColorSelect.value;
    const price = parseInt(sellPriceInput.value);

    if (!customerId || customerId === "") {
        return;
    }
    if (isNaN(price) || price <= 0) {
        return;
    }

    fetch(`https://${GetParentResourceName()}/submitSalesOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ customerId, model, colorId, price })
    });
    
    closeAllDealer();
});

btnCancelSell.addEventListener('click', () => {
    document.querySelector('.nav-btn[data-panel="dashboard"]').click();
});

// Boss HR Actions (Hire, Promote, Fire)
btnEmployeeHire.addEventListener('click', () => {
    const targetId = employeeTargetSelect.value;
    if (!targetId || targetId === "") return;
    fetch(`https://${GetParentResourceName()}/triggerBossAction`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'hire', targetId })
    });
    closeAllDealer();
});

btnEmployeePromote.addEventListener('click', () => {
    const targetId = employeeTargetSelect.value;
    if (!targetId || targetId === "") return;
    fetch(`https://${GetParentResourceName()}/triggerBossAction`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'promote', targetId })
    });
    closeAllDealer();
});

btnEmployeeFire.addEventListener('click', () => {
    const targetId = employeeTargetSelect.value;
    if (!targetId || targetId === "") return;
    fetch(`https://${GetParentResourceName()}/triggerBossAction`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'fire', targetId })
    });
    closeAllDealer();
});

// Customer Payment Agreement Overlay Buttons
btnPaymentDecline.addEventListener('click', () => {
    paymentContainer.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/declineSalesOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ offer: currentOffer })
    });
    currentOffer = null;
});

btnPaymentAccept.addEventListener('click', () => {
    const signature = signatureInput.value.trim();
    if (signature === "") {
        signatureInput.style.borderColor = "#ef4444";
        signatureInput.focus();
        return;
    }
    
    const paymentMethod = document.querySelector('input[name="payment-method-radio"]:checked').value;
    
    paymentContainer.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/acceptSalesOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ offer: currentOffer, paymentMethod, signature })
    });
    currentOffer = null;
});

signatureInput.addEventListener('input', () => {
    signatureInput.style.borderColor = "rgba(255, 255, 255, 0.06)";
});

// Spawn Demo vehicle trigger
btnSpawnShowroom.addEventListener('click', () => {
    const val = spawnCarSelect.value;
    if (val) {
        fetch(`https://${GetParentResourceName()}/spawnShowroomDemo`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ model: val })
        });
        closeAllDealer();
    }
});

// Render Dealer transaction ledger rows
function renderLedgerTable(records) {
    ledgerTbody.innerHTML = "";
    if (records.length === 0) {
        ledgerTbody.innerHTML = `<tr><td colspan="5" style="text-align: center; color: #64748b; padding: 20px;">No transaction records available.</td></tr>`;
        return;
    }

    records.forEach(row => {
        const tr = document.createElement('tr');
        tr.innerHTML = `
            <td>${row.buyer}</td>
            <td>${row.brand}</td>
            <td>${row.name}</td>
            <td style="font-family: monospace;">${row.plate}</td>
            <td style="color: #34d399; font-family: monospace; font-weight: 700;">$${row.price.toLocaleString()}</td>
        `;
        ledgerTbody.appendChild(tr);
    });
}

// Render Dealer Catalog pricing items list
function renderDealerCatalog() {
    dealerCatalogList.innerHTML = "";
    vehicleCatalog.forEach(car => {
        const row = document.createElement('div');
        row.className = "catalog-item-row";

        row.innerHTML = `
            <div class="catalog-item-info">
                <span class="cat-name">${car.brand} ${car.name}</span>
                <span class="cat-model">${car.model}</span>
            </div>
            <div class="catalog-item-actions">
                <input type="number" class="cat-price-input" id="price-input-${car.model}" value="${car.price}">
                <button class="btn-save-price" data-model="${car.model}">Save Price</button>
            </div>
        `;

        row.querySelector('.btn-save-price').addEventListener('click', () => {
            const inputVal = parseInt(document.getElementById(`price-input-${car.model}`).value);
            if (isNaN(inputVal) || inputVal <= 0) return;
            
            fetch(`https://${GetParentResourceName()}/updateVehiclePrice`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ model: car.model, price: inputVal })
            });
            
            // update locally
            car.price = inputVal;
        });

        dealerCatalogList.appendChild(row);
    });
}

// Escape key listener to close active NUI window
window.addEventListener('keyup', (event) => {
    if (event.key === 'Escape') {
        if (!showroomContainer.classList.contains('hidden')) {
            closeAllShowroom();
        } else if (!dealerContainer.classList.contains('hidden')) {
            closeAllDealer();
        }
    }
});
