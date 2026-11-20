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

const packageDestinations = {
  'Zanzibar Beach Escape': 'Zanzibar',
  'Zanzibar Group Getaway': 'Zanzibar',
  'Cape Town Discovery': 'Cape Town',
  'Marrakech Medina and Atlas': 'Marrakech',
  'Maasai Mara Safari': 'Maasai Mara',
  'Dubai City Break': 'Dubai'
};

function selectPackage(packageName) {
  const packageField = form.elements.package_name;
  const destinationField = form.elements.preferred_destination;
  if (packageField) packageField.value = packageName;
  if (destinationField) destinationField.value = packageDestinations[packageName] || '';
  if (packageName === 'Zanzibar Group Getaway') form.elements.category.value = 'Group Trip';
}

document.querySelectorAll('[data-package]').forEach(link => {
  link.addEventListener('click', () => selectPackage(link.dataset.package));
});

form.elements.package_name.addEventListener('change', event => {
  if (event.target.value) selectPackage(event.target.value);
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
