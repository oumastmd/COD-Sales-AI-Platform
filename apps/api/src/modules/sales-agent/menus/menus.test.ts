import { describe, expect, it } from 'vitest';
import type { ShopCatalog } from '../../catalog/catalog.service.js';
import { inboundContent } from '../../whatsapp/inbound-message.service.js';
import { CHOICE, categoriesMenu, categoryMenu, confirmChoices, mainMenu, offersMenu, productMenu } from './menus.js';
import { isBrowseChoice } from './menu-builder.js';

const variant = (id: string, label: string, stock = 3, hasPhoto = true) => ({ id, options: label ? label.split(' · ') : [], label, inStock: stock > 0, stock, hasPhoto });
const catalog: ShopCatalog = {
  categories: [
    { id: 'aaaaaaaa-0000-0000-0000-000000000001', name: 'Parfums', description: '' },
    { id: 'bbbbbbbb-0000-0000-0000-000000000002', name: 'Vide', description: '' },
  ],
  products: Array.from({ length: 12 }, (_, i) => ({
    id: `${String(i).padStart(8, '0')}-1111-1111-1111-111111111111`,
    name: i === 0 ? 'Parfum Oud Royal Édition Très Spéciale Longue' : `Parfum ${i}`,
    categoryId: 'aaaaaaaa-0000-0000-0000-000000000001',
    categoryName: 'Parfums',
    optionNames: ['Contenance'],
    description: '',
    priceDh: 100 + i,
    bestSeller: i === 5,
    altNames: [],
    sellingPoints: [],
    hasVideo: false,
    variants: [variant(`v${i}000000-2222-2222-2222-222222222222`, '50 ml'), variant(`w${i}000000-2222-2222-2222-222222222222`, '100 ml', 0)],
  })),
  packs: [{ id: 'cccccccc-0000-0000-0000-000000000003', name: 'Pack Hammam', composition: 'Savon + crème', priceDh: 85 }],
  offers: [{ id: 'dddddddd-0000-0000-0000-000000000004', name: '2 pièces', kind: 'free_shipping', minQuantity: 2, discountPercent: null, specialPriceDh: null, targetProductId: null, endsOn: '2026-12-31' }],
} as unknown as ShopCatalog;

describe('clickable menus', () => {
  it('keep within the limits of WhatsApp: 3 buttons of 20 characters, 10 rows of 24', () => {
    expect(mainMenu().choices.items).toHaveLength(3);
    const list = categoryMenu(catalog, CHOICE.category('aaaaaaaa-0000-0000-0000-000000000001'))!;
    expect(list.choices.type).toBe('list');
    expect(list.choices.items).toHaveLength(10);
    for (const menu of [mainMenu(), list, productMenu(catalog.products[0]!), offersMenu(catalog)!]) {
      for (const item of menu.choices.items) {
        expect(item.title.length).toBeLessThanOrEqual(menu.choices.type === 'buttons' ? 20 : 24);
        expect(item.id.length).toBeLessThanOrEqual(256);
      }
      expect(menu.body.length).toBeLessThanOrEqual(1024);
    }
  });

  it('put the best sellers first, and leave out an empty category', () => {
    expect(categoryMenu(catalog, CHOICE.category('aaaaaaaa-0000-0000-0000-000000000001'))!.choices.items[0]!.title).toBe('Parfum 5');
    expect(categoriesMenu(catalog)!.choices.items.map((i) => i.title)).toEqual(['Parfums']);
  });

  it('write the offers in the body and list the packs with their price', () => {
    const menu = offersMenu(catalog)!;
    expect(menu.body).toContain('التوصيل مجاني ابتداء من 2');
    expect(menu.choices.items).toEqual([{ id: CHOICE.pack('cccccccc-0000-0000-0000-000000000003'), title: 'Pack Hammam', description: '85 درهم · Savon + crème' }]);
  });

  it('show a product with its photo, its price, what is in stock and « order now »', () => {
    const menu = productMenu(catalog.products[1]!);
    expect(menu.body).toContain('101 درهم');
    expect(menu.body).toContain('50 ml');
    expect(menu.body).not.toContain('100 ml');
    expect(menu.photoVariantIds).toEqual(['v1000000-2222-2222-2222-222222222222']);
    expect(menu.choices.items[0]!.id).toBe('o:p_00000001');
  });

  it('answer the browsing taps on the server, and leave ordering to the agent', () => {
    for (const id of ['m:offers', 'm:cats', 'c:aaaaaaaa', 'p:p_00000001', 'k:pk_cccccccc']) expect(isBrowseChoice(id)).toBe(true);
    for (const id of ['o:p_00000001', 'confirm:yes', 'confirm:edit', 'm:human']) expect(isBrowseChoice(id)).toBe(false);
    expect(confirmChoices().items.map((i) => i.id)).toEqual(['confirm:yes', 'confirm:edit']);
  });

  it('read a tap from WhatsApp as a text, with what was tapped', () => {
    const button = inboundContent({ id: 'w1', from: '212600000000', type: 'interactive', interactive: { type: 'button_reply', button_reply: { id: 'm:offers', title: 'العروض والباقات' } } });
    expect(button).toMatchObject({ kind: 'text', body: 'العروض والباقات' });
    expect(JSON.parse(button.payload)).toEqual({ reply: { id: 'm:offers', title: 'العروض والباقات' } });
    const row = inboundContent({ id: 'w2', from: '212600000000', type: 'interactive', interactive: { type: 'list_reply', list_reply: { id: 'p:p_00000001', title: 'Parfum 1' } } });
    expect(JSON.parse(row.payload)).toMatchObject({ reply: { id: 'p:p_00000001' } });
    expect(inboundContent({ id: 'w3', from: '212600000000', type: 'interactive' }).kind).toBe('unsupported');
  });
});
