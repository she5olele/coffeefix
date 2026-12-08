-- CoffeeFix — seed: configuration and starting catalogue (NOT demo data).
-- Everything here is editable from the admin dashboard afterwards.
-- Demo accounts and requests for testing live in supabase/demo.sql and are labelled DEMO.

insert into public.roles (code, name_ar, name_en) values
  ('customer', 'عميل', 'Customer'),
  ('technician', 'فني', 'Technician'),
  ('company_manager', 'مدير شركة صيانة', 'Company manager'),
  ('admin', 'مسؤول', 'Administrator'),
  ('super_admin', 'مسؤول أعلى', 'Super admin')
on conflict (code) do nothing;

insert into public.platform_settings (key, value, description, requires_super_admin) values
  ('platform_name', '{"ar":"كوفي فيكس","en":"CoffeeFix"}', 'Displayed name', false),
  ('contact', '{"email":"hello@coffeefix.app","phone":"","whatsapp":"","address_ar":"القاهرة، مصر"}', 'Public contact details', false),
  ('logo_path', 'null', 'Path in the public-assets bucket', false),
  ('currency', '"EGP"', 'Currency code', true),
  ('timezone', '"Africa/Cairo"', 'Platform timezone', true),
  ('default_commission_rate', '0.12', 'Commission on labor only (0–1)', false),
  ('matching_weights', '{"specialization":0.35,"proximity":0.25,"rating":0.20,"availability":0.15,"price":0.05}', 'Weights for technician ranking; must sum to 1', false),
  ('invitation_expiry_hours', '{"emergency":0.5,"urgent":2,"normal":24}', 'Hours a technician has to answer an invitation', false),
  ('urgency_options', '[{"key":"emergency","ar":"طارئ: الماكينة متوقفة تماماً","en":"Emergency: equipment completely out of service"},{"key":"urgent","ar":"عاجل: تعمل لكن بها مشكلة كبيرة","en":"Urgent: operating with a serious issue"},{"key":"normal","ar":"عادي: صيانة دورية أو مشكلة غير حرجة","en":"Normal: routine maintenance or a non-critical issue"}]', 'Urgency levels shown to customers', false),
  ('cancellation_rules', '{"free_until":"technician_assigned","reason_required_after":"technician_assigned","blocked_from":["repair_in_progress","awaiting_confirmation","disputed"]}', 'Customer cancellation rules (enforced in transition_request)', false),
  ('notifications', '{"in_app":true,"email":false,"whatsapp":false}', 'Enabled channels; email and WhatsApp need a provider', false),
  ('security', '{"min_password_length":10,"max_requests_per_hour":10}', 'Security settings', true)
on conflict (key) do nothing;

-- Greater Cairo launch areas
insert into public.service_areas (governorate, name_ar, name_en, sort_order) values
  ('Cairo', 'مدينة نصر', 'Nasr City', 1),
  ('Cairo', 'مصر الجديدة', 'Heliopolis', 2),
  ('Cairo', 'التجمع الخامس / القاهرة الجديدة', 'New Cairo (Fifth Settlement)', 3),
  ('Cairo', 'الرحاب', 'El Rehab', 4),
  ('Cairo', 'مدينتي', 'Madinaty', 5),
  ('Cairo', 'المعادي', 'Maadi', 6),
  ('Cairo', 'وسط البلد', 'Downtown', 7),
  ('Cairo', 'الزمالك', 'Zamalek', 8),
  ('Cairo', 'المقطم', 'Mokattam', 9),
  ('Cairo', 'شبرا', 'Shubra', 10),
  ('Cairo', 'العاصمة الإدارية', 'New Administrative Capital', 11),
  ('Giza', 'المهندسين', 'Mohandessin', 12),
  ('Giza', 'الدقي', 'Dokki', 13),
  ('Giza', 'الشيخ زايد', 'Sheikh Zayed', 14),
  ('Giza', 'السادس من أكتوبر', '6th of October', 15),
  ('Giza', 'الهرم وفيصل', 'Haram & Faisal', 16),
  ('Qalyubia', 'العبور', 'El Obour', 17)
on conflict do nothing;

-- Categories (main) and subtypes
insert into public.equipment_categories (slug, name_ar, name_en, sort_order) values
  ('espresso-machines', 'ماكينات الإسبريسو', 'Espresso Machines', 1),
  ('coffee-grinders', 'مطاحن القهوة', 'Coffee Grinders', 2),
  ('water-filtration', 'أنظمة فلترة المياه', 'Water Filtration Systems', 3),
  ('ice-machines', 'ماكينات الثلج', 'Coffee Ice Machines', 4),
  ('other-equipment', 'معدات تحضير أخرى', 'Other Coffee Preparation Equipment', 5)
on conflict (slug) do nothing;

insert into public.equipment_categories (parent_id, slug, name_ar, name_en, sort_order)
select p.id, v.slug, v.name_ar, v.name_en, v.ord
from (values
  ('espresso-machines', 'espresso-single-group', 'ماكينة مجموعة واحدة', 'Single-group machines', 1),
  ('espresso-machines', 'espresso-two-group', 'ماكينة مجموعتين', 'Two-group machines', 2),
  ('espresso-machines', 'espresso-three-group', 'ماكينة ثلاث مجموعات', 'Three-group machines', 3),
  ('espresso-machines', 'espresso-automatic', 'ماكينات أوتوماتيكية تجارية', 'Commercial automatic machines', 4),
  ('espresso-machines', 'espresso-traditional', 'ماكينات تقليدية تجارية', 'Commercial traditional espresso machines', 5),
  ('coffee-grinders', 'grinder-on-demand', 'مطحنة حسب الطلب', 'On-demand grinders', 1),
  ('coffee-grinders', 'grinder-espresso', 'مطحنة إسبريسو تجارية', 'Commercial espresso grinders', 2),
  ('coffee-grinders', 'grinder-filter', 'مطحنة قهوة فلتر', 'Filter coffee grinders', 3),
  ('coffee-grinders', 'grinder-bulk', 'مطحنة تجارية بكميات كبيرة', 'Commercial bulk grinders', 4),
  ('water-filtration', 'water-commercial-filter', 'فلاتر مياه تجارية', 'Commercial water filters', 1),
  ('water-filtration', 'water-ro', 'أنظمة التناضح العكسي', 'Reverse osmosis systems', 2),
  ('water-filtration', 'water-pumps', 'مضخات المياه', 'Water pumps', 3),
  ('water-filtration', 'water-cartridge', 'تغيير خراطيش الفلتر', 'Filter cartridge replacement', 4),
  ('ice-machines', 'ice-maker', 'ماكينات ثلج تجارية', 'Commercial ice makers', 1),
  ('ice-machines', 'ice-maintenance', 'صيانة ماكينات الثلج', 'Ice machine maintenance', 2),
  ('ice-machines', 'ice-water-supply', 'مشاكل إمداد المياه', 'Water supply problems', 3),
  ('other-equipment', 'other-brewers', 'ماكينات تحضير تجارية', 'Commercial brewers', 1),
  ('other-equipment', 'other-batch-brewers', 'ماكينات باتش برو', 'Batch brewers', 2),
  ('other-equipment', 'other-accessories', 'إكسسوارات معدات القهوة', 'Coffee equipment accessories', 3)
) as v(parent, slug, name_ar, name_en, ord)
join public.equipment_categories p on p.slug = v.parent
on conflict (slug) do nothing;

insert into public.equipment_brands (name) values
  ('La Marzocco'), ('Nuova Simonelli'), ('Victoria Arduino'), ('Rancilio'), ('Faema'), ('La Cimbali'),
  ('Wega'), ('Astoria'), ('Sanremo'), ('Dalla Corte'), ('Expobar'), ('Gaggia'), ('Franke'),
  ('Mahlkönig'), ('Mazzer'), ('Anfim'), ('Fiorenzato'), ('Eureka'), ('Ceado'), ('Compak'), ('Ditting'),
  ('BWT'), ('Everpure'), ('Brita'),
  ('Scotsman'), ('Hoshizaki'), ('Manitowoc'), ('Ice-O-Matic'),
  ('Bunn'), ('Fetco'), ('Marco')
on conflict (name) do nothing;

insert into public.equipment_models (brand_id, category_id, name)
select b.id, c.id, v.model
from (values
  ('La Marzocco', 'espresso-two-group', 'Linea PB'),
  ('La Marzocco', 'espresso-two-group', 'GB5 S'),
  ('La Marzocco', 'espresso-three-group', 'Strada'),
  ('Nuova Simonelli', 'espresso-two-group', 'Appia Life'),
  ('Nuova Simonelli', 'espresso-two-group', 'Aurelia Wave'),
  ('Victoria Arduino', 'espresso-two-group', 'Eagle One'),
  ('Victoria Arduino', 'espresso-two-group', 'Black Eagle'),
  ('Rancilio', 'espresso-two-group', 'Classe 9'),
  ('Rancilio', 'espresso-two-group', 'Classe 5'),
  ('Faema', 'espresso-traditional', 'E71'),
  ('Faema', 'espresso-traditional', 'E61 Legend'),
  ('La Cimbali', 'espresso-two-group', 'M100'),
  ('La Cimbali', 'espresso-two-group', 'M26'),
  ('Franke', 'espresso-automatic', 'A600'),
  ('Mahlkönig', 'grinder-on-demand', 'E65S'),
  ('Mahlkönig', 'grinder-filter', 'EK43'),
  ('Mazzer', 'grinder-espresso', 'Super Jolly'),
  ('Mazzer', 'grinder-espresso', 'Major'),
  ('Anfim', 'grinder-on-demand', 'SP II'),
  ('Fiorenzato', 'grinder-on-demand', 'F64 EVO'),
  ('Eureka', 'grinder-on-demand', 'Atom 75'),
  ('Ditting', 'grinder-bulk', 'KR1203'),
  ('Hoshizaki', 'ice-maker', 'IM-45'),
  ('Scotsman', 'ice-maker', 'AC 86'),
  ('Fetco', 'other-batch-brewers', 'CBS-2131XTS'),
  ('Bunn', 'other-batch-brewers', 'ICB')
) as v(brand, cat, model)
join public.equipment_brands b on b.name = v.brand
join public.equipment_categories c on c.slug = v.cat
on conflict (brand_id, name) do nothing;

insert into public.problem_types (category_id, name_ar, name_en, sort_order)
select c.id, v.ar, v.en, v.ord
from (values
  ('espresso-machines', 'الماكينة لا تعمل', 'Machine does not turn on', 1),
  ('espresso-machines', 'لا تسخن / ضغط الغلاية منخفض', 'Not heating / low boiler pressure', 2),
  ('espresso-machines', 'تسريب مياه', 'Water leak', 3),
  ('espresso-machines', 'مشكلة في البخار', 'Steam wand problem', 4),
  ('espresso-machines', 'ضغط الاستخلاص غير مستقر', 'Unstable extraction pressure', 5),
  ('espresso-machines', 'صيانة دورية وإزالة ترسبات', 'Routine service and descaling', 6),
  ('coffee-grinders', 'المطحنة لا تعمل', 'Grinder does not run', 1),
  ('coffee-grinders', 'طحن غير منتظم / تغيير الشفرات', 'Uneven grind / burr replacement', 2),
  ('coffee-grinders', 'جرعة غير دقيقة', 'Inaccurate dosing', 3),
  ('water-filtration', 'تغيير خرطوشة الفلتر', 'Filter cartridge change', 1),
  ('water-filtration', 'ضعف ضغط المياه', 'Low water pressure', 2),
  ('water-filtration', 'تسريب في النظام', 'System leak', 3),
  ('ice-machines', 'لا تنتج ثلجاً', 'Not producing ice', 1),
  ('ice-machines', 'مشكلة في إمداد المياه', 'Water supply problem', 2),
  ('ice-machines', 'تنظيف وتعقيم', 'Cleaning and sanitising', 3),
  ('other-equipment', 'الماكينة لا تعمل', 'Equipment does not turn on', 1),
  ('other-equipment', 'مشكلة في التسخين', 'Heating problem', 2)
) as v(cat, ar, en, ord)
join public.equipment_categories c on c.slug = v.cat
where not exists (select 1 from public.problem_types p where p.category_id = c.id and p.name_en = v.en);

insert into public.service_categories (slug, name_ar, name_en, sort_order) values
  ('repair', 'إصلاح عطل', 'Repair', 1),
  ('preventive', 'صيانة وقائية دورية', 'Preventive maintenance', 2),
  ('installation', 'تركيب', 'Installation', 3),
  ('descaling', 'إزالة الترسبات', 'Descaling', 4),
  ('filter-replacement', 'تغيير الفلاتر', 'Filter replacement', 5),
  ('inspection', 'فحص وتشخيص', 'Inspection and diagnosis', 6)
on conflict (slug) do nothing;
