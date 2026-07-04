// Job Recruitment Portal — T&C Signature UI Script

let offerData = null;

// ─── Job config per type ───────────────────────────────────────────────
const JOB_CONFIG = {
    police: {
        theme:    'police',
        icon:     'fa-shield-halved',
        dept:     'Los Santos Police Department',
        location: 'Mission Row PD',
        salary:   'Competitive (Grade-based)',
        terms: [
            { t: '<strong>Conduct & Professionalism:</strong> You must maintain the highest standards of conduct at all times. Misconduct, corruption, or abuse of authority will result in immediate dismissal.' },
            { t: '<strong>Chain of Command:</strong> You are required to follow the directives of superior officers unless they are unlawful. Insubordination is grounds for disciplinary action.' },
            { t: '<strong>Use of Force:</strong> Lethal force is a last resort. Officers must attempt de-escalation before resorting to weapons. All discharge of firearms must be reported.' },
            { t: '<strong>Confidentiality:</strong> All active investigations, suspect information, and departmental communications are strictly confidential and must not be shared with civilians.' },
            { t: '<strong>Duty Hours:</strong> Officers must report to the station at the start of each shift and change into uniform before going on-duty. Salary is only paid while on active duty.' },
            { t: '<strong>Resignation:</strong> Officers wishing to resign must notify a superior officer. Abandoning duty without notice may result in a dishonorable discharge.' },
        ]
    },
    ambulance: {
        theme:    'ambulance',
        icon:     'fa-circle-h',
        dept:     'Pillbox Medical Center — EMS Division',
        location: 'Pillbox Hill Hospital',
        salary:   'Competitive (Grade-based)',
        terms: [
            { t: '<strong>Patient Care:</strong> Every patient deserves immediate, professional medical attention without discrimination. Patient welfare is your primary duty at all times.' },
            { t: '<strong>Medical Ethics:</strong> You must not share patient medical records or treatment details with unauthorized parties. Patient confidentiality is legally binding.' },
            { t: '<strong>Billing Compliance:</strong> All treatment charges must be processed through official billing. Unauthorized discounts or overcharges are grounds for dismissal.' },
            { t: '<strong>Duty Protocol:</strong> Change into EMS uniform at the hospital to clock on-duty. Civil clothes denotes off-duty status. Salary is only paid while on active duty.' },
            { t: '<strong>Emergency Response:</strong> All 911 medical calls must be responded to promptly. Failure to respond to active emergency calls without valid reason is a disciplinary offense.' },
            { t: '<strong>Chain of Command:</strong> Follow directives from the Chief Medical Officer. HR decisions made by supervisors are final unless formally appealed.' },
        ]
    },
    bike_dealer: {
        theme:    'dealer',
        icon:     'fa-motorcycle',
        dept:     'Los Santos Bike Dealership',
        location: 'LS Bike Showroom',
        salary:   'Commission-based',
        terms: [
            { t: '<strong>Sales Conduct:</strong> All vehicle sales must be completed through official channels. Unauthorized discounts or side deals are strictly prohibited.' },
            { t: '<strong>Customer Service:</strong> Treat every customer with respect and professionalism. Customer complaints escalate to the Dealer Boss immediately.' },
            { t: '<strong>Vehicle Inventory:</strong> Do not spawn, modify, or use dealership vehicles for personal use. All inventory must be accounted for at all times.' },
            { t: '<strong>On-Duty Requirement:</strong> You must be in uniform and clocked in to sell vehicles. Off-duty status does not permit sales floor access.' },
            { t: '<strong>Payment Handling:</strong> All transactions must be processed via the official payment terminal. Cash must be deposited to the society account same shift.' },
            { t: '<strong>Non-Compete:</strong> You may not work at any competing dealership while employed. Violation results in immediate termination.' },
        ]
    },
    sports_dealer: {
        theme:    'dealer',
        icon:     'fa-car-side',
        dept:     'Los Santos Sports Car Dealership',
        location: 'LS Sports Showroom',
        salary:   'Commission-based',
        terms: [
            { t: '<strong>Sales Conduct:</strong> All vehicle sales must be completed through official channels. Unauthorized discounts or side deals are strictly prohibited.' },
            { t: '<strong>Customer Service:</strong> Treat every customer with respect and professionalism. Customer complaints escalate to the Dealer Boss immediately.' },
            { t: '<strong>Vehicle Inventory:</strong> Do not spawn, modify, or use dealership vehicles for personal use. All inventory must be accounted for at all times.' },
            { t: '<strong>On-Duty Requirement:</strong> You must be in uniform and clocked in to sell vehicles. Off-duty status does not permit sales floor access.' },
            { t: '<strong>Payment Handling:</strong> All transactions must be processed via the official payment terminal. Cash must be deposited to the society account same shift.' },
            { t: '<strong>Non-Compete:</strong> You may not work at any competing dealership while employed. Violation results in immediate termination.' },
        ]
    },
    oldage_dealer: {
        theme:    'dealer',
        icon:     'fa-car',
        dept:     'Los Santos Classic Car Dealership',
        location: 'LS Classic Motors Showroom',
        salary:   'Commission-based',
        terms: [
            { t: '<strong>Sales Conduct:</strong> All vehicle sales must be completed through official channels. Unauthorized discounts or side deals are strictly prohibited.' },
            { t: '<strong>Customer Service:</strong> Treat every customer with respect and professionalism. Customer complaints escalate to the Dealer Boss immediately.' },
            { t: '<strong>Vehicle Inventory:</strong> Do not spawn, modify, or use dealership vehicles for personal use. All inventory must be accounted for at all times.' },
            { t: '<strong>On-Duty Requirement:</strong> You must be in uniform and clocked in to sell vehicles. Off-duty status does not permit sales floor access.' },
            { t: '<strong>Payment Handling:</strong> All transactions must be processed via the official payment terminal. Cash must be deposited to the society account same shift.' },
            { t: '<strong>Non-Compete:</strong> You may not work at any competing dealership while employed. Violation results in immediate termination.' },
        ]
    }
};

// ─── Message listener ──────────────────────────────────────────────────
window.addEventListener('message', function(event) {
    const data = event.data;

    if (data.action === 'showOffer') {
        offerData = data;
        showOffer(data);
    }
    else if (data.action === 'closeAll') {
        closeAll();
    }
});

// ─── Show Offer ────────────────────────────────────────────────────────
function showOffer(data) {
    const cfg = JOB_CONFIG[data.jobType] || JOB_CONFIG['police'];

    // Apply theme to <html>
    document.documentElement.setAttribute('data-theme', cfg.theme);

    // Fill header
    document.getElementById('dept-icon').className = 'fa-solid ' + cfg.icon;
    document.getElementById('offer-from').innerText = (data.bossName || 'Your Employer') + ' is offering you a position at';
    document.getElementById('offer-dept').innerText = cfg.dept;
    document.getElementById('offer-rank-badge').innerText = (data.gradeName || 'Recruit') + ' — Grade ' + (data.grade ?? 0);

    // Fill detail pills
    document.getElementById('detail-job').innerText = data.jobLabel || 'Employee';
    document.getElementById('detail-salary').innerText = cfg.salary;
    document.getElementById('detail-location').innerText = cfg.location;

    // Fill terms
    const scroll = document.getElementById('terms-scroll');
    scroll.innerHTML = '';
    cfg.terms.forEach((term, i) => {
        const div = document.createElement('div');
        div.className = 'term-item';
        div.innerHTML = `
            <div class="term-num">${i + 1}</div>
            <div class="term-text">${term.t}</div>
        `;
        scroll.appendChild(div);
    });

    // Reset signature
    const sigInput = document.getElementById('sig-input');
    sigInput.value = '';
    sigInput.classList.remove('signed');
    document.getElementById('btn-accept').disabled = true;

    document.getElementById('offer-container').classList.remove('hidden');
    document.getElementById('confirm-container').classList.add('hidden');
}

// ─── Signature typing validation ───────────────────────────────────────
document.getElementById('sig-input').addEventListener('input', function() {
    const val = this.value.trim();
    const acceptBtn = document.getElementById('btn-accept');
    if (val.length >= 3) {
        acceptBtn.disabled = false;
        this.classList.add('signed');
    } else {
        acceptBtn.disabled = true;
        this.classList.remove('signed');
    }
});

// ─── Accept ────────────────────────────────────────────────────────────
document.getElementById('btn-accept').addEventListener('click', function() {
    const sig = document.getElementById('sig-input').value.trim();
    if (!sig || sig.length < 3) return;

    document.getElementById('offer-container').classList.add('hidden');

    // Show confirmation
    document.getElementById('confirm-icon').className = 'confirm-icon success';
    document.getElementById('confirm-icon').innerHTML = '<i class="fa-solid fa-circle-check"></i>';
    document.getElementById('confirm-title').innerText = 'Welcome to the Team!';
    document.getElementById('confirm-msg').innerText =
        'You have signed your employment contract and joined the department. Report to your supervisor.';
    document.getElementById('confirm-sig-display').innerText = '✍️ ' + sig;
    document.getElementById('confirm-container').classList.remove('hidden');

    // Send acceptance to client
    fetch(`https://${GetParentResourceName()}/acceptOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ signature: sig, offerToken: offerData?.offerToken })
    });

    // Auto-close after 3.5s
    setTimeout(() => closeAll(), 3500);
});

// ─── Decline ───────────────────────────────────────────────────────────
document.getElementById('btn-decline').addEventListener('click', function() {
    document.getElementById('offer-container').classList.add('hidden');

    document.getElementById('confirm-icon').className = 'confirm-icon declined';
    document.getElementById('confirm-icon').innerHTML = '<i class="fa-solid fa-circle-xmark"></i>';
    document.getElementById('confirm-title').innerText = 'Offer Declined';
    document.getElementById('confirm-msg').innerText =
        'You have declined this employment offer. You may re-apply at any time.';
    document.getElementById('confirm-sig-display').innerText = '';
    document.getElementById('confirm-container').classList.remove('hidden');

    fetch(`https://${GetParentResourceName()}/declineOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ offerToken: offerData?.offerToken })
    });

    setTimeout(() => closeAll(), 2500);
});

// ─── ESC key ───────────────────────────────────────────────────────────
window.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') {
        // Treat ESC as decline if offer is open
        if (!document.getElementById('offer-container').classList.contains('hidden')) {
            document.getElementById('btn-decline').click();
        }
    }
});

// ─── Close all ─────────────────────────────────────────────────────────
function closeAll() {
    document.getElementById('offer-container').classList.add('hidden');
    document.getElementById('confirm-container').classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeUI`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
}
