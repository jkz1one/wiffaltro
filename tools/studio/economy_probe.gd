extends Node
const Economy=preload("res://studio/economy_document.gd")
var failures:=0
func need(ok: bool,label: String)->void:
	if not ok:failures+=1;printerr("STUDIO_ECONOMY_FAIL ",label)
func _ready()->void:call_deferred("exercise")
func exercise()->void:
	var reopen:=OS.get_environment("WIFFALTRO_STUDIO_ECONOMY_REOPEN")
	if not reopen.is_empty():
		var saved:=Economy.open_revision(reopen)
		need(not saved.is_empty() and Economy.encode(saved).sha256_text()==reopen,"cold immutable revision exact")
		var quote:=Economy.purchase_trial(saved,"D01",1,0)
		need(not quote.is_empty() and quote.after==4 and quote.receipt_paid==14,"cold revised price uses actual ledger")
		need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
		print("STUDIO_ECONOMY_COLD failures=",failures)
		get_tree().quit(0 if failures==0 else 1);return
	var rows:=Economy.catalog()
	var draft:=Economy.new_document()
	need(not draft.is_empty() and rows.has("BAT-CON-01") and rows.has("D01"),"authored ownership and presentation catalog")
	if draft.is_empty():get_tree().quit(1);return
	var authority:=SeasonSponsorCatalog.ownership_catalog()
	print("STUDIO_ECONOMY_CATALOG gear_sponsor=",rows.size())
	var original:=Economy.purchase_trial(draft,"BAT-CON-01",1,0)
	var changed:=Economy.set_price(draft,"BAT-CON-01",11)
	var quote:=Economy.purchase_trial(changed,"BAT-CON-01",1,0)
	need(not original.is_empty() and original.before==18 and original.price==10 and original.after==8 and original.receipt_paid==10 and original.resale==5,"exact original purchase rule")
	need(not quote.is_empty() and quote.before==18 and quote.price==11 and quote.after==7 and quote.receipt_paid==11 and quote.resale==5,"actual tuned-price ledger and floor half receipt resale")
	var sponsor:=Economy.set_price(changed,"D01",14)
	var offer:=Economy.purchase_trial(sponsor,"D01",1,0)
	need(not offer.is_empty() and offer.before==18 and offer.after==4 and offer.receipt_paid==14 and offer.resale==7,"actual sponsor quote")
	var blocked:=Economy.purchase_trial(Economy.set_price(sponsor,"D01",20),"D01",1,0)
	need(not blocked.is_empty() and not blocked.affordable and blocked.after==null,"actual affordability rejection")
	need(SeasonSponsorCatalog.ownership_catalog()==authority and SeasonGearCatalog.item("BAT-CON-01").price==10,"original authored catalog and all prices intact")
	need(Economy.set_price(draft,"D01",-1).is_empty() and Economy.set_price(draft,"D01",3.5).is_empty() and Economy.set_price(draft,"fake",10).is_empty(),"invalid draft fields rejected")
	var path:=Economy.save_revision(sponsor)
	need(not path.is_empty() and Economy.encode(Economy.open_revision(path.get_file().get_basename()))==Economy.encode(sponsor),"immutable exact reopened draft")
	need(not FileAccess.file_exists("user://wiffaltro-installed-career-v1.json"),"no installed Career save")
	print("STUDIO_ECONOMY_CONTROLLED failures=",failures)
	get_tree().quit(0 if failures==0 else 1)
