// The 11 flows of docs/04-flutter-app/prototype-to-flutter-migration.md §7, on the desktop layout (1280 × 800).
import { test, expect } from '@playwright/test';
import { DESKTOP, trackErrors, open, shot } from './helpers.js';

test.use({ viewport: DESKTOP });

const side = (page, label) => page.locator(`.side button.nav[aria-label="${label}"]`);
const main = (page) => page.locator('.main');

async function nav(page, label) {
  await side(page, label).click();
  await expect(side(page, label)).toHaveClass(/\bon\b/);
}

async function badge(page, label) {
  const b = side(page, label).locator('.badge');
  return (await b.count()) ? Number(await b.innerText()) : 0;
}

async function openConversation(page, name) {
  await nav(page, 'Conversations');
  await main(page).getByRole('button', { name: new RegExp(name) }).first().click();
}

let errors;
test.beforeEach(async ({ page }) => {
  errors = trackErrors(page);
  await open(page, 'Desktop');
});
test.afterEach(async () => {
  expect(errors).toEqual([]);
});

test('1 · AI question: notification → answer → conversation → learned for everyone', async ({ page }) => {
  expect(await badge(page, 'Questions de l’IA')).toBe(4);
  expect(await badge(page, 'Ce que l’IA a appris')).toBe(7);
  await nav(page, 'Notifications');
  await main(page).getByRole('button', { name: /graver un prénom/ }).click();
  await expect(main(page).getByText('Vous pouvez graver un prénom sur la bague ?').first()).toBeVisible();
  await main(page).getByRole('button', { name: 'Pas de gravure, mais nous pouvons ajouter une petite carte avec le prénom.' }).click();
  await main(page).getByRole('radio', { name: 'Retenir pour toutes les clientes' }).click();
  await main(page).getByRole('button', { name: 'Envoyer à la cliente' }).click();
  await expect(page.getByText('Réponse envoyée. L’IA la retient pour toutes les clientes.')).toBeVisible();
  expect(await badge(page, 'Questions de l’IA')).toBe(3);
  expect(await badge(page, 'Ce que l’IA a appris')).toBe(8);
  await page.locator('.toast').getByRole('button', { name: 'Voir' }).click();
  await expect(main(page).getByText(/ajouter une petite carte avec le prénom, offerte/).first()).toBeVisible();
  await shot(page, 'flow01-conversation-after-answer');
  await nav(page, 'Ce que l’IA a appris');
  await expect(main(page).getByText('Vous pouvez graver un prénom sur la bague ?').first()).toBeVisible();
});

test('2 · New order: validate in one gesture → confirmed → confirmation in the conversation', async ({ page }) => {
  expect(await badge(page, 'Validation')).toBe(3);
  await nav(page, 'Validation');
  await expect(main(page).getByText('Kenza Moussaoui')).toBeVisible();
  await main(page).getByRole('button', { name: 'Valider la commande' }).click();
  await expect(page.getByText('Commande validée. La cliente a été prévenue.')).toBeVisible();
  expect(await badge(page, 'Validation')).toBe(2);
  await shot(page, 'flow02-validated');
  await page.getByRole('button', { name: 'Annuler', exact: true }).click();
  await expect(page.getByText('Validation annulée. La commande attend de nouveau.')).toBeVisible();
  expect(await badge(page, 'Validation')).toBe(3);
  await main(page).getByRole('button', { name: 'Valider la commande' }).click();
  await expect(page.getByText('Commande validée. La cliente a été prévenue.')).toBeVisible();
  await openConversation(page, 'Kenza');
  await expect(main(page).getByText(/Commande #1043 confirmée\. Total : 228\sDH/).first()).toBeVisible();
});

test('3 · Unknown city: answer with fee and delay → city added to the table', async ({ page }) => {
  await nav(page, 'Villes et livraison');
  await expect(main(page).getByRole('switch', { name: 'Tiznit desservie' })).toHaveCount(0);
  await nav(page, 'Questions de l’IA');
  await main(page).getByRole('button', { name: 'Question suivante' }).click();
  await expect(main(page).getByText('Wach kat siftou l Tiznit ?').first()).toBeVisible();
  await shot(page, 'flow03-unknown-city');
  await expect(main(page).getByRole('textbox', { name: 'Tarif' })).toHaveValue('25');
  await expect(main(page).getByRole('switch', { name: /Ajouter Tiznit au tableau des villes/ })).toBeChecked();
  await main(page).getByRole('button', { name: 'Oui, nous livrons à Tiznit en 48 h, pour 25 DH.' }).click();
  await main(page).getByRole('button', { name: 'Ajouter Tiznit et répondre' }).click();
  await expect(page.getByText(/Tiznit ajoutée aux villes\./)).toBeVisible();
  await nav(page, 'Villes et livraison');
  await expect(main(page).getByRole('switch', { name: 'Tiznit desservie' })).toBeChecked();
  await expect(main(page).getByRole('textbox', { name: 'Tarif Tiznit' })).toHaveValue('25');
  await shot(page, 'flow03-city-added');
});

test('4 · Blocked reply: sandbox → blocked in the log → new AI question → rule in Quality and rules', async ({ page }) => {
  await nav(page, 'Bac à sable');
  await main(page).getByRole('button', { name: 'Wach hada or massif ?' }).click();
  await expect(main(page).getByText(/Réponse bloquée par le contrôle/)).toBeVisible();
  await expect(main(page).getByText('Bloqué : phrase interdite « or massif ». Rien n’est envoyé.')).toBeVisible();
  await expect(page.getByText('Bac à sable : réponse bloquée (« or massif »)')).toBeVisible();
  expect(await badge(page, 'Questions de l’IA')).toBe(5);
  await shot(page, 'flow04-sandbox-blocked');
  await nav(page, 'Qualité et règles');
  await expect(main(page).getByRole('button', { name: 'Retirer or massif' })).toBeVisible();
});

test('5 · Missing photo: catalogue alert → product sheet → photo added', async ({ page }) => {
  expect(await badge(page, 'Catalogue')).toBe(3);
  await nav(page, 'Catalogue');
  await main(page).getByRole('button', { name: /Photos manquantes/ }).click();
  await main(page).getByRole('button', { name: /Boucles d’oreilles Perle/ }).click();
  const addPhoto = main(page).getByRole('button', { name: 'Ajouter la photo' });
  await expect(addPhoto).toBeVisible();
  await shot(page, 'flow05-missing-photo');
  await addPhoto.click();
  await expect(page.getByText('Photo ajoutée. L’IA peut maintenant l’envoyer.')).toBeVisible();
  expect(await badge(page, 'Catalogue')).toBe(2);
});

test('6 · Take over: conversation → you reply → hand back to the AI', async ({ page }) => {
  await openConversation(page, 'Khadija');
  await main(page).getByRole('button', { name: /Prendre la main/ }).first().click();
  await expect(page.getByText('Vous avez la main. L’IA ne répond plus à cette cliente.')).toBeVisible();
  await main(page).getByRole('textbox', { name: 'Votre message' }).fill('Bonsoir Khadija, je m’occupe de votre commande.');
  await main(page).getByRole('button', { name: /Envoyer/ }).last().click();
  await expect(main(page).getByText('Bonsoir Khadija, je m’occupe de votre commande.').first()).toBeVisible();
  await shot(page, 'flow06-human-reply');
  await main(page).getByRole('button', { name: /Rendre la main/ }).first().click();
  await expect(page.getByText('L’IA reprend la conversation.')).toBeVisible();
});

test('7 · Global pause: switch → red banner everywhere → reactivate', async ({ page }) => {
  await page.locator('.side button[role="switch"]').click();
  await page.getByRole('button', { name: 'Mettre l’IA en pause' }).click();
  const banner = page.getByText('L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.');
  await expect(banner).toBeVisible();
  await nav(page, 'Commandes');
  await expect(banner).toBeVisible();
  await shot(page, 'flow07-paused');
  await page.getByRole('button', { name: /Réactiver/ }).click();
  await expect(banner).toHaveCount(0);
  await expect(page.getByText('L’IA est réactivée. Elle répond de nouveau.')).toBeVisible();
});

test('8 · Quiet hours: simulate night → banner → notifications kept until 08:00', async ({ page }) => {
  await page.locator('.side button.nav', { hasText: 'Simuler la nuit' }).click();
  await expect(page.getByText(/Horaires calmes · notifications suspendues jusqu’à 08:00/)).toBeVisible();
  await nav(page, 'Bac à sable');
  await main(page).getByRole('button', { name: 'Wach hada or massif ?' }).click();
  await expect(page.getByText('Horaires calmes : notification gardée pour 08:00.')).toBeVisible();
  await expect(page.getByText('Bac à sable : réponse bloquée (« or massif »)')).toHaveCount(0);
  await shot(page, 'flow08-quiet-hours');
});

test('9 · Exchange or complaint: routed to a human → marked as handled', async ({ page }) => {
  await nav(page, 'Bac à sable');
  await main(page).getByRole('button', { name: 'Bghit nbeddel l’bague' }).click();
  await expect(main(page).getByText('Conversation placée dans « À traiter par un humain »')).toBeVisible();
  expect(await badge(page, 'À traiter par un humain')).toBe(3);
  await nav(page, 'À traiter par un humain');
  await main(page).getByRole('button', { name: 'Marquer comme traité' }).first().click();
  expect(await badge(page, 'À traiter par un humain')).toBe(2);
  await shot(page, 'flow09-human-done');
});

test('10 · Costs: cost per conversation and per order → costs screen with the free share', async ({ page }) => {
  await openConversation(page, 'Khadija');
  await expect(main(page).getByText(/Gratuit jusqu’au|Coût : /).first()).toBeVisible();
  await nav(page, 'Coûts');
  await expect(main(page).getByText(/gratuit/i).first()).toBeVisible();
  await expect(main(page).getByText(/par commande/).first()).toBeVisible();
  await shot(page, 'flow10-costs');
});

test('11 · Home: each tile leads to the screen where you act', async ({ page }) => {
  const tiles = [
    [/Questions de l’IA La plus ancienne/, 'Questions de l’IA'],
    [/Commandes à valider/, 'Validation'],
    [/demandes à traiter par un humain/, 'À traiter par un humain'],
    [/^Répondre$/, 'Questions de l’IA'],
    [/Tester l’IA dans le bac à sable/, 'Bac à sable'],
    [/^Ce que l’IA a appris/, 'Ce que l’IA a appris'],
    [/^Statistiques$/, 'Statistiques'],
  ];
  for (const [name, target] of tiles) {
    await nav(page, 'Accueil');
    await main(page).getByRole('button', { name }).first().click();
    await expect(side(page, target)).toHaveClass(/\bon\b/);
  }
});

test('Guided demo runs from start to end', async ({ page }) => {
  test.setTimeout(120_000);
  await page.locator('.side button.nav', { hasText: 'Démo guidée' }).click();
  const next = page.getByRole('button', { name: 'Étape suivante' });
  await expect(next).toBeVisible();
  const end = page.getByRole('dialog', { name: 'Fin de la démo' });
  for (let i = 0; i < 80 && !(await end.isVisible()); i++) {
    if (await next.isVisible()) await next.click();
    await page.waitForTimeout(250);
  }
  await expect(end).toBeVisible();
  await shot(page, 'demo-end');
  await end.getByRole('button', { name: 'Explorer librement' }).click();
  await expect(end).toHaveCount(0);
});
