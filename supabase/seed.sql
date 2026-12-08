-- Fictional sample-only brands. No real contacts or companies are represented.
insert into public.templates(code,name,style,config,min_plan) values
('minimalis','Minimalis','minimal','{"palette":["#ffffff","#17243b","#2457d6","#e7edf5","#718096"]}','free'),
('korporat','Korporat','corporate','{"palette":["#ffffff","#173e9e","#2457d6","#e7edf5","#718096"]}','free'),
('kreatif','Kreatif','creative','{"palette":["#fff8f0","#2457d6","#18a999","#ffb84d","#17243b"]}','pro'),
('festival','Event/Festival','festival','{"palette":["#17243b","#2457d6","#ffb84d","#ffffff","#18a999"]}','pro'),
('startup','Startup','startup','{"palette":["#f6f8fc","#2457d6","#18a999","#17243b","#ffffff"]}','pro'),
('editorial','Elegan/Editorial','editorial','{"palette":["#ffffff","#17243b","#718096","#e7edf5","#2457d6"]}','business'),
('komunitas','Komunitas/Grassroots','community','{"palette":["#faf7ef","#5a6b4d","#c48d58","#17243b","#ffffff"]}','business'),
('esports','Olahraga/Esports','esports','{"palette":["#111827","#2457d6","#18a999","#ffb84d","#ffffff"]}','business')
on conflict(code) do nothing;
insert into public.brands(organization_id,name,niche,audience_tags,budget_min,budget_max,regions,is_global,is_sample)
values
(null,'[SAMPLE] Kopi Pagi','{"fnb","lifestyle"}','{"young-adult","urban"}',5000000,30000000,'{"nasional"}',true,true),
(null,'[SAMPLE] Tekno Cerdas','{"technology","education"}','{"student","professional"}',10000000,50000000,'{"jabodetabek"}',true,true),
(null,'[SAMPLE] Gerak Sehat','{"sports","health"}','{"family","active"}',3000000,20000000,'{"jawa-tengah"}',true,true),
(null,'[SAMPLE] Ruang Kreasi','{"creative","fashion"}','{"creator","community"}',5000000,25000000,'{"nasional"}',true,true)
on conflict do nothing;
