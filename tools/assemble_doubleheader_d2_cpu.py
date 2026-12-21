"""Derive the D2 opening CPU dialect without editing any fingerprinted source."""
from hashlib import sha256

GENERAL = 'src/gameplay/season/successor_league_general_v2/'
D2 = 'src/gameplay/season/successor_live_play_v1/d2_cpu/'
PINS = {
    'physical_context': '3d2a82a4c20a4e32f24030713abf2d749a8210f9e6fe88271f0f39a0baa68556',
    'physical_league': '6c58f487ecfa2d3c4e1392cec14ae2d19651da2d70f723d702dda8ffcafe19f6',
    'physical_report': '2da1374b12704cbcec29f9a9e0394f10a07414c45f6e25a1175f97e6a8a222c0',
    'physical_request': 'dbb36eb77032ee54cd105a2fb9164a3fb5ce6c580a25eb0ddff37eeca70569d1',
    'physical_runner': '5457ad68d5699468b164c3a89fe97ed6d670c960b175206b7f521371f106cd44',
}


def replace(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f'Unexpected D2 source seam: {old}')
    return source.replace(old, new, 1)


def derive(payload):
    derived = {}
    for name, pin in PINS.items():
        data = payload[GENERAL + name + '.gd']
        if sha256(data).hexdigest() != pin:
            raise ValueError(f'D2 CPU source pin changed: {name}')
        code = data.decode()
        for target in PINS:
            code = code.replace(f'res://{GENERAL}{target}.gd', f'res://{D2}{target}.gd')
        if name == 'physical_context':
            start = code.index('\tif not value is Dictionary:')
            end = code.index('\n\nstatic func matches', start)
            code = code[:start] + (
                '\tif not OS.has_feature("wiffaltro_doubleheader_d1_compat_v1") or not value is Dictionary: return false\n'
                '\tvar tier: Variant=value.get("tier")\n'
                '\treturn SeasonOwnership._whole(tier,2,4) and ClubCareer.same(value,LeagueRules.capture_tier("doubleheader",int(tier)))\n'
            ) + code[end:]
            code = replace(code, 'or state.away_team == null or state.home_team == null:', (
                'or state.away_team == null or state.home_team == null:\n\t\treturn false\n'
                '\tif not state.away_team.ai_base or not state.home_team.ai_base \\\n'
                '\t\tor not scheduled_cpu(state.away_team.league_pair.get("game",-1)):'
            ))
            code += '''
static func scheduled_cpu(id: Variant) -> bool:
	if not SeasonOwnership._whole(id,0,32): return false
	if id>=30: return true # Postseason fixture derivation is checked by the native bracket resolver.
	for fixture: Dictionary in SeasonDoubleheaderRules.schedule():
		if fixture.id==id: return fixture.away!=0 and fixture.home!=0
	return false
'''
            code = replace(code, 'preload("physical_workload.gd")', f'preload("res://{GENERAL}physical_workload.gd")')
        elif name == 'physical_report':
            code = replace(code, 'VERSION: int = 114', 'VERSION: int = 214')
            code = replace(code, 'physical-successor-general-v7-r2', 'physical-doubleheader-d2-opening-v1')
            code = replace(code, 'if value.pair[0].game != value.pair[1].game:',
                           'if not Context.scheduled_cpu(value.pair[0].game) or value.pair[0].game != value.pair[1].game:')
        elif name == 'physical_runner':
            core = f'load("res://{GENERAL}physical_core.gd")'
            report = f'load("res://{D2}physical_report.gd")'
            code = replace(code, f'{core}.capture(_lab)', f'{report}.capture(_lab)')
            code = replace(code, f'{core}.accepted(report, state.pitch_catalog)', f'{report}.valid(report, state.pitch_catalog)')
        derived[D2 + name + '.gd'] = code.encode()
    if any(path in payload for path in derived):
        raise ValueError('D2 CPU assembly path already exists')
    return derived
