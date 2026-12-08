import json
O='wf/notes/investigations/arch-refactor-2026-12-08/'
cols=['path','title','archived','archive_index_row','status_evidence','delivered_evidence','last_commit','gap']
R=[]
def a(path,title,arch,idx,st,dl,lc,gap): R.append(dict(zip(cols,[path,title,arch,idx,st,dl,lc,gap])))
H='wf/archive/'
for p,t,i,dl in [
 ('customizable-arena-ui/specs/customizable-arena-ui.md','可自訂競技場介面規格','archive/README.md:8','archive/README.md:8 「實作及正式網站驗證完成」；commit 1ffa697、043d888'),
 ('customizable-arena-ui/plans/customizable-arena-ui.md','可自訂競技場介面實作計畫','archive/README.md:9','043d888 docs: 封存介面計畫並記錄正式站驗收'),
 ('rival-wizards-prebattle/specs/rival-wizards-prebattle.md','對手巫師與戰前介面規格','archive/README.md:10','06016fe 封存；d6f3204、e1f0b4c、aae6902 為實作'),
 ('rival-wizards-prebattle/plans/rival-wizards-prebattle.md','對手巫師與戰前介面計畫','archive/README.md:11','06016fe'),
 ('rival-wizard-ai/specs/rival-wizard-ai.md','對手巫師 AI 規格','archive/README.md:12','3b5aac8 封存；1232fed 為實作'),
 ('rival-wizard-ai/plans/rival-wizard-ai.md','對手巫師 AI 計畫','archive/README.md:13','3b5aac8'),
 ('bear-trap-plan-2026-11-23.md','捕獸夾實作計畫','archive/README.md:7（原路徑欄寫 plans/bear-trap.md）','079c602 實作、193affd 同步完成狀態')]:
    a(H+p,t,'是（wf/archive/）',i,'檔頭第一行為「> 封存 2026-12-08，…」' if '/' in p else '檔頭第一行為標題「# 捕獸夾實作計畫」，無「> 封存」行（STRUCTURE.md:65 要求）',dl,'—','')
a(H+'v3-first-slice-plan-2026-11-25.md','V3 第一切片執行計畫','是（wf/archive/）','無：archive/README.md 無此檔的列（索引共 7 列、wf/archive 有 8 個封存檔）','檔頭第一行為標題「# V3 第一切片執行計畫」，無「> 封存」行','commit bc227ce 2026-11-25「同步 V3 第一切片產品文件並封存計畫」；03b15e1 feat 套用 V3','2026-11-25','索引缺列；且 wf/org/design/assets/README.md:28 與 specs/v3-first-slice.md:3 直接連到本檔（STRUCTURE.md:66 規定只連索引）')
D='wf/org/design/assets/'
a(D+'specs/bear-trap.md','捕獸夾切片規格','否（仍在 wf/org/design/assets/specs/）','—','bear-trap.md:7「捕獸夾與定身已於 079c602 實作…本規格保留維護，實作計畫已封存」；:57「qa 另以真 UI 試玩判斷…工程通過不等於…趣味已獲使用者接受」','design/assets/README.md roadmap「捕獸夾 T01 已落地，工程驗證完成…真人趣味…未驗」；docs/combat-prototype.md:105 驗收紀錄；git 079c602','2026-11-24','實作與計畫封存已完成、規格未封存；README 自述「真人趣味未驗」')
a(D+'specs/v3-first-slice.md','V3 第一切片：戰鬥數值尺度','否','—','v3-first-slice.md:7「本規格是 2026-11-25 提案，不是落地完成宣告」（檔內仍寫提案）','design/assets/README.md roadmap 列 V3「實作完成，工程驗收通過…待遊戲策劃確認規則與平衡；計畫已封存」；decisions.md:18 定案（暫定）；commit 03b15e1、bc227ce','2026-11-25','檔內狀態字樣與 README 不一致；數值標「暫定」待策劃確認；計畫已封存、規格未封存')
a('wf/org/dev/assets/v3-sandbox-2026-11-25/spec.md','V3 第一切片：戰鬥數值尺度（沙盤用快照）','否','—','spec.md:7 同樣寫「2026-11-25 提案，不是落地完成宣告」；:3 連到 ../README.md、../plans/v3-first-slice.md、../data/v3-first-slice-proposal.json（3 條均不存在）','同批沙盤證據（v3-sandbox README）；V3 已落地見上列','2026-11-25','為 specs/v3-first-slice.md 的早期快照（6517 bytes 對 14396）；連結壞 3 條')
a(D+'specs/cheating-arena-v2.md','詐賭競技場 V2 — 手牌與魔法石切片','否','—','design/assets/README.md:20「V2 手牌魔法石第一切片已落地…完整 V2 仍未完成」','plans/cheating-arena.md:9、:19、:27 標第一、二、三切片已落地','2026-11-23','自述 V2 完整未完成，非整份完成')
a(D+'specs/cheating-arena.md','詐賭競技場 — 玩法規格提案','否','—','cheating-arena.md:5 註「2026-11-17：本文件保留前版基礎規則；…改以 V2 規格」；標題為「提案」','design/assets/README.md roadmap「詐賭競技場快版 已落地並獲試玩接受」','2026-11-23','部分被 V2 取代、部分仍為基礎規則；檔內無整份完成字樣')
a(D+'specs/visuals.md','詐賭競技場 — 視角、骨架與紙娃娃','否','—','visuals.md:13「以下投影公式、骨架欄位與分層方式是實作提案」','docs/combat-prototype.md:89 Godot 以程式繪製部件、45° 俯視投影','2026-11-23','無狀態字樣；舊 Canvas 素材提案與現役 Godot 繪製並存，缺證據判斷是否整份完成')
a(D+'plans/cheating-arena.md','詐賭競技場 — 分期開發計畫','否','—','plans/cheating-arena.md:7 捕獸夾已交付；:9、:19、:27 V2 第一、二、三切片已落地；README roadmap「P4 完整內容與 P5 平衡 後續」','—','2026-11-23','仍有後續階段（P4／P5），非整份完成；:13、:17、:23、:33、:99 驗證敘述為 npm test／build／E2E 舊環境')
a(D+'audits/pd10-2026-11-25/README.md','PD10 作弊啟動瓶頸分析計畫','否','—','README.md:5「分析已完成，判讀與驗證界線見結論；以下保留本次分析契約」','SESSION-LOG.md:20 與 design/assets/README.md roadmap：PD10「四組比較及換石 v1 追試完成…待策劃／真人回看」','2026-11-25','分析計畫已完成；結論待回看，未封存')
a('wf/workflows/planning.md','planning — 規劃入口','否','—','364 bytes 入口檔，非 spec／plan 本體','—','2026-11-23','不適用')
json.dump({'contract':'wf-table/1','source':'docs-inventory-specs.md','extracted':'2026-12-08','columns':cols,'rows':R},open(O+'docs-specs-plans.json','w',encoding='utf8',newline='\n',),ensure_ascii=False,indent=0)
print(len(R))
