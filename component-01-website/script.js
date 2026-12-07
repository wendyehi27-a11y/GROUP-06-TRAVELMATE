const menuButton = document.querySelector('.menu-toggle');
const nav = document.querySelector('.main-nav');
const form = document.querySelector('#enquiry-form');
const statusMessage = document.querySelector('#form-success');
const submitButton = form.querySelector('[type="submit"]');

if (menuButton && nav) {
  menuButton.addEventListener('click', () => {
    const isOpen = nav.classList.toggle('open');
    menuButton.setAttribute('aria-expanded', String(isOpen));
    menuButton.setAttribute('aria-label', isOpen ? 'Close navigation' : 'Open navigation');
    menuButton.textContent = isOpen ? '×' : '☰';
  });

  nav.querySelectorAll('a').forEach(link => link.addEventListener('click', () => {
    nav.classList.remove('open');
    menuButton.setAttribute('aria-expanded', 'false');
    menuButton.setAttribute('aria-label', 'Open navigation');
    menuButton.textContent = '☰';
  }));
}

const packageGrid = document.querySelector('.package-grid');
const packageSelect = form.elements.package_name;
const packageDestinations = new Map();

function selectPackage(packageName) {
  const destination = packageDestinations.get(packageName) || '';
  if (packageSelect) packageSelect.value = packageName;
  if (form.elements.preferred_destination) {
    form.elements.preferred_destination.value = destination;
  }
  if (/group/i.test(packageName)) {
    form.elements.category.value = 'Group Trip';
  }
}

function escapeHtml(value = '') {
  return String(value).replace(/[&<>"']/g, char => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;',
    '"': '&quot;', "'": '&#39;'
  })[char]);
}

function formatDate(value) {
  if (!value) return 'To be confirmed';
  return new Date(`${value}T00:00:00`).toLocaleDateString('en-NG', {
    day: 'numeric', month: 'short', year: 'numeric'
  });
}

function imageClassFor(destination = '') {
  const name = destination.toLowerCase();
  if (name.includes('zanzibar')) return 'package-img-zanzibar';
  if (name.includes('cape town')) return 'package-img-cape';
  if (name.includes('marrakech')) return 'package-img-marrakech';
  if (name.includes('mara')) return 'package-img-mara';
  if (name.includes('dubai')) return 'package-img-dubai';
  return 'package-img-zanzibar';
}

async function loadPackages() {
  const config = window.TRAVELMATE_CONFIG || {};
  const key = config.supabasePublishableKey;
  const baseUrl = config.supabaseUrl;

  if (!baseUrl || !key || !packageGrid || !packageSelect) {
    throw new Error('Supabase settings or package list are missing.');
  }

  const headers = {
    apikey: key,
    Authorization: `Bearer ${key}`
  };

  const packagesUrl = new URL('/rest/v1/packages', baseUrl);
  packagesUrl.search = new URLSearchParams({
    select: 'id,name,duration_days,price,currency,description,accommodation_details,included_activities,exclusions,booking_conditions,destinations(name)',
    status: 'eq.Open',
    order: 'name.asc'
  });

  const departuresUrl = new URL('/rest/v1/package_departures', baseUrl);
  departuresUrl.search = new URLSearchParams({
    select: 'package_id,start_date,end_date,spaces_available,status',
    status: 'in.(Open,Full)',
    order: 'start_date.asc'
  });

  const [packagesResponse, departuresResponse] = await Promise.all([
    fetch(packagesUrl, { headers }),
    fetch(departuresUrl, { headers })
  ]);

  if (!packagesResponse.ok) throw new Error(`Packages request failed: ${packagesResponse.status}`);
  if (!departuresResponse.ok) throw new Error(`Departures request failed: ${departuresResponse.status}`);

  const [packages, departures] = await Promise.all([
    packagesResponse.json(),
    departuresResponse.json()
  ]);

  const departuresByPackage = new Map();
  departures.forEach(departure => {
    const list = departuresByPackage.get(departure.package_id) || [];
    list.push(departure);
    departuresByPackage.set(departure.package_id, list);
  });

  packageDestinations.clear();
  packageSelect.replaceChildren(new Option('I’m still exploring', ''));

  packageGrid.innerHTML = packages.map((pkg, index) => {
    const destinationRecord = Array.isArray(pkg.destinations)
      ? pkg.destinations[0]
      : pkg.destinations;
    const destination = destinationRecord?.name || 'Travel package';
    const packageDepartures = departuresByPackage.get(pkg.id) || [];
    const nextDeparture = packageDepartures[0];

    packageDestinations.set(pkg.name, destination);
    packageSelect.add(new Option(pkg.name, pkg.name));

    const price = new Intl.NumberFormat('en-NG').format(Number(pkg.price || 0));
    const currency = pkg.currency === 'NGN' ? '₦' : `${pkg.currency || 'NGN'} `;
    const duration = `${pkg.duration_days} DAYS`;
    const spaces = nextDeparture
      ? `${nextDeparture.spaces_available} available`
      : 'Contact us';
    const departureText = nextDeparture
      ? `${formatDate(nextDeparture.start_date)} – ${formatDate(nextDeparture.end_date)}`
      : 'To be confirmed';

    return `
      <article class="package-card">
        <div class="package-image ${imageClassFor(destination)}">
          <span class="package-number">${String(index + 1).padStart(2, '0')}</span>
          <span class="package-duration">${escapeHtml(duration)}</span>
        </div>
        <div class="package-body">
          <div class="package-location">${escapeHtml(destination)} <span>OPEN</span></div>
          <h3>${escapeHtml(pkg.name)}</h3>
          <p>${escapeHtml(pkg.description || '')}</p>
          <div class="package-bottom">
            <span>From <strong>${currency}${price}</strong> / person</span>
            <a href="#enquiry" data-package="${escapeHtml(pkg.name)}"
              class="round-arrow dark-arrow"
              aria-label="Enquire about ${escapeHtml(pkg.name)}">↗</a>
          </div>
          <details class="package-details">
            <summary>Trip details <span>＋</span></summary>
            <dl>
              <dt>Departure</dt><dd>${escapeHtml(departureText)}</dd>
              <dt>Spaces</dt><dd>${escapeHtml(spaces)}</dd>
              <dt>Stay</dt><dd>${escapeHtml(pkg.accommodation_details || 'Contact us for details')}</dd>
              <dt>Included</dt><dd>${escapeHtml(pkg.included_activities || 'Contact us for details')}</dd>
              <dt>Not included</dt><dd>${escapeHtml(pkg.exclusions || 'Contact us for details')}</dd>
              <dt>Conditions</dt><dd>${escapeHtml(pkg.booking_conditions || 'Contact us for details')}</dd>
            </dl>
          </details>
        </div>
      </article>`;
  }).join('');

  if (packages.length === 0) {
    packageGrid.innerHTML = '<p>No open packages are available right now.</p>';
  }

  document.querySelectorAll('.sample-note').forEach(note => {
    note.textContent = 'Packages and departures shown from the shared TravelMate database.';
  });
}

packageGrid?.addEventListener('click', event => {
  const link = event.target.closest('[data-package]');
  if (link) selectPackage(link.dataset.package);
});

packageSelect?.addEventListener('change', event => {
  if (event.target.value) selectPackage(event.target.value);
});

loadPackages().catch(error => {
  console.error('Could not load TravelMate packages:', error);
  if (packageGrid) {
    packageGrid.innerHTML =
      '<p>Packages could not be loaded right now. Please try again shortly.</p>';
  }
});

function showStatus(message, kind = 'success') {
  statusMessage.textContent = message;
  statusMessage.dataset.kind = kind;
  statusMessage.classList.add('visible');
}

form.addEventListener('submit', async event => {
  event.preventDefault();
  statusMessage.classList.remove('visible');
  submitButton.disabled = true;
  submitButton.textContent = 'Sending…';

  const formData = Object.fromEntries(new FormData(form).entries());
  const payload = {
    ...formData,
    number_of_travellers: Number(formData.number_of_travellers),
    budget: formData.budget === '' ? null : Number(formData.budget),
    status: 'New',
    source: 'TravelMate website',
    submitted_at: new Date().toISOString()
  };

  try {
    const webhookUrl = window.TRAVELMATE_CONFIG?.enquiryWebhookUrl?.trim();
    if (webhookUrl) {
      const response = await fetch(webhookUrl, {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify(payload)
      });
      if (!response.ok) throw new Error(`Webhook returned ${response.status}`);
      showStatus(`Thank you, ${payload.full_name}. Your enquiry has been sent to TravelMate. Our team will be in touch.`);
    } else {
      const key = 'travelmate-demo-enquiries';
      const saved = JSON.parse(localStorage.getItem(key) || '[]');
      saved.push(payload);
      localStorage.setItem(key, JSON.stringify(saved));
      showStatus(`Thank you, ${payload.full_name}. This demo saved your enquiry in this browser only. The shared enquiry connection is not configured yet.`);
    }
    form.reset();
    form.elements.number_of_travellers.value = '2';
  } catch (error) {
    showStatus('We could not send your enquiry just now. Please try again or contact TravelMate directly.', 'error');
  } finally {
    submitButton.disabled = false;
    submitButton.innerHTML = 'Send my enquiry <span>↗</span>';
  }
});
