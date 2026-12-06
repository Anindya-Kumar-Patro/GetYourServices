-- Shoe laundry (user, 2026-12-06): a new service category, quick-job flow,
-- with four shoe services. Odia/Hindi names are machine drafts (TODO review).
-- Sort order puts it third: the customer home shows the first three
-- categories as tiles (Tailoring, Laundry, Shoe laundry) plus "More".

insert into public.service_categories (slug, name, flow_types, icon, sort) values
  ('shoe_care', '{"en": "Shoe laundry", "or": "ଜୋତା ଧୁଆ", "hi": "जूता धुलाई"}', '{quick_job}', 'shoe_care', 3);

update public.service_categories c set sort = v.sort
from (values ('tailoring', 1), ('laundry', 2), ('shoe_care', 3), ('alteration', 4), ('dry_clean', 5),
             ('embroidery', 6), ('fabric', 7)) as v(slug, sort)
where c.slug = v.slug;

insert into public.garment_types (category_id, slug, name, sort)
select c.id, v.slug, v.name::jsonb, v.sort
from public.service_categories c
cross join (values
  ('sneaker_clean', '{"en": "Sneaker cleaning", "or": "ସ୍ନିକର୍ ସଫା", "hi": "स्नीकर की सफ़ाई"}', 1),
  ('leather_shoe_care', '{"en": "Leather shoes: clean and polish", "or": "ଚମଡ଼ା ଜୋତା ସଫା ଓ ପଲିସ୍", "hi": "चमड़े के जूते: सफ़ाई और पॉलिश"}', 2),
  ('sandal_clean', '{"en": "Sandals and chappals", "or": "ସାଣ୍ଡାଲ୍ ଓ ଚପଲ", "hi": "सैंडल और चप्पल"}', 3),
  ('sole_whitening', '{"en": "Sole whitening", "or": "ସୋଲ୍ ଧଳା କରିବା", "hi": "सोल की सफ़ेदी"}', 4)
) as v(slug, name, sort)
where c.slug = 'shoe_care';
