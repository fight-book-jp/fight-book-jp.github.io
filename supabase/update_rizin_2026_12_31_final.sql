-- 大晦日（超RIZIN.6 師走の尾張名古屋下剋上祭り）を、公式の最終カード（全18試合・試合順つき）に更新する
-- Supabase の SQL Editor に全部貼り付けて「Run」を押してください。何度実行しても結果は同じです。
--
-- 出典：RIZIN公式「超RIZIN.6 対戦カード/見所解説」（12/27更新） https://jp.rizinff.com/_ct/17874052
--   ・12/27 グスタボの負傷（膝蓋前滑液包炎）で「ルイス・グスタボ vs. 朝倉未来」は中止 → この試合は削除（予想・コメントも消えます）
--   ・すでにある試合は、予想を残したまま試合順・階級だけ直す。ない試合を追加する
--   ・ord：狼煙三番勝負 其の壱＝1 … RIZIN甲子園＝4、第1試合＝5 … 第14試合（メイン）＝18

-- ①〜④ を1つの命令で実行（SQL Editor は命令ごとに接続が変わることがあるため、一時テーブルは使わない）
with card(ord, fa, fb, fa_name, fb_name, weight, title) as (values
  (1,  'souru-hamaguchi',   'daisuke-kobayashi',      '濱口奏琉',                     '小林大介',                 '狼煙三番勝負 其の壱・57.0kg（5分2R）', false),
  (2,  'alan-yamaniha',     'n-yuto-yamamoto',        'アラン“ヒロ”ヤマニハ',          '山本有人',                 '狼煙三番勝負 其の弍・61.0kg（5分2R）', false),
  (3,  'masashi-inada',     'kosuke-kindaichi',       '稲田将',                       '金田一孝介',               '狼煙三番勝負 其の参・120.0kg（5分2R）', false),
  (4,  null,                null,                     '松尾クリスチャンアキラ',       '金子蒼空',                 'RIZIN甲子園2026 決勝・61.0kg（5分2R）', false),
  (5,  'genji-umeno',       'n-ryotaro-ihara',        '梅野源治',                     '井原良太郎',               'バンタム級 61.0kg', false),
  (6,  'hinotori',          'tatsuki-shinotsuka',     '火の鳥',                       '篠塚辰樹',                 'フライ級 57.0kg', false),
  (7,  'yutaro-muramoto',   'erson-yamamoto',         '村元友太郎',                   '山本アーセン',             'フライ級 57.0kg', false),
  (8,  'daichi-tomizawa',   'n-donmai-kawabata',      '冨澤大智',                     'ドンマイ川端',             '59.0kg契約', false),
  (9,  'hiroya-kondo',      'joe-hiramoto',           'ヒロヤ',                       '平本丈',                   'フライ級 57.0kg', false),
  (10, 'jose-torres',       'enzo-massami-iamazato',  'ホセ・トーレス',               'ヤマザト・エンゾ・マサミ', '下剋上マッチ1・57.0kg', false),
  (11, 'karamov',           'n-toshiki-mitsui',       'ヴガール・ケラモフ',           '三井俊希',                 '下剋上マッチ・66.0kg', false),
  (12, 'koike',             'hyuma-yasui',            'クレベル・コイケ',             '安井飛馬',                 '下剋上マッチ2・66.0kg', false),
  (13, 'saori-oshima',      'natalia-kuziutina',      '大島沙緒里',                   'ナターシャ・クジュティナ', '女子スーパーアトム級 49.0kg', true),
  (14, 'tsuyoshi-sudario',  'king-edokpolo',          'スダリオ剛',                   'エドポロキング',           'ヘビー級GP JAPAN 決勝・120.0kg', false),
  (15, 'shinya-aoki',       'taisei-sakuraba',        '青木真也',                     '桜庭大世',                 'ライト級 71.0kg（青木真也 引退試合）', false),
  (16, 'suzuki',            'ya-man',                 '鈴木千裕',                     'YA-MAN',                   'フェザー級 66.0kg', false),
  (17, 'sabatello',         'yrysbek-tilenov',        'ダニー・サバテロ',             'イリスベク・ティレノフ',   'バンタム級 61.0kg', true),
  (18, 'shaydullaev',       'akimoto',                'ラジャブアリ・シェイドゥラエフ', '秋元強真',               'フェザー級 66.0kg（メイン）', true)
),
-- ① 中止になった試合を削除（グスタボ vs 朝倉未来）
cancelled as (
  delete from public.fight_bouts
   where event_id = 'rizin-2026-12-31' and fa_name = 'ルイス・グスタボ' and fb_name = '朝倉未来'
  returning id
),
-- ② すでにある試合：予想を残したまま、試合順・選手キー・階級・タイトル表示を合わせる
updated as (
  update public.fight_bouts b
     set ord = c.ord, fa = c.fa, fb = c.fb, weight = c.weight, title = c.title
    from card c
   where b.event_id = 'rizin-2026-12-31' and b.fa_name = c.fa_name and b.fb_name = c.fb_name
  returning b.id
),
-- ③ 公式カードにない試合のうち、まだ誰も予想していないものは消す（手で入れた仮の試合など）
leftovers as (
  delete from public.fight_bouts b
   where b.event_id = 'rizin-2026-12-31'
     and not (b.fa_name = 'ルイス・グスタボ' and b.fb_name = '朝倉未来')
     and not exists (select 1 from card c where c.fa_name = b.fa_name and c.fb_name = b.fb_name)
     and not exists (select 1 from public.predictions p where p.bout_id = b.id)
  returning b.id
),
-- ④ ない試合を追加
inserted as (
  insert into public.fight_bouts (event_id, ord, fa, fb, fa_name, fb_name, rule, weight, title)
  select 'rizin-2026-12-31', c.ord, c.fa, c.fb, c.fa_name, c.fb_name, 'mma', c.weight, c.title
    from card c
   where not exists (select 1 from public.fight_bouts b
                      where b.event_id = 'rizin-2026-12-31' and b.fa_name = c.fa_name and b.fb_name = c.fb_name)
  returning id
)
select (select count(*) from cancelled) as 中止で削除, (select count(*) from updated) as 更新,
       (select count(*) from leftovers) as 仮の試合を削除, (select count(*) from inserted) as 追加;

-- 大会情報（予想の締め切りは開始の13:00）
update public.fight_events
   set name = '超RIZIN.6 師走の尾張名古屋下剋上祭り', starts_at = '2026-12-31 13:00:00+09',
       venue = 'バンテリンドーム ナゴヤ（愛知・名古屋）', source_url = 'https://jp.rizinff.com/_ct/17874052', status = 'public'
 where id = 'rizin-2026-12-31';

-- 確認用：18行になっていればOK（公式カードにない試合が残っていたら、それも表示されます）
select b.ord, b.fa_name, b.fb_name, b.weight, b.title,
       (select count(*) from public.predictions p where p.bout_id = b.id) as predictions
  from public.fight_bouts b where b.event_id = 'rizin-2026-12-31' order by b.ord;
