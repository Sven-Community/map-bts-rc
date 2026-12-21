# ===================================================================
# ===================================================================
# Purpose:
#   Iterates over the models folder to report event sounds not precached
# ===================================================================
# ===================================================================
import os;
import re;
import json;

gpWorkspace: str = os.path.dirname( os.path.dirname( os.path.dirname( __file__ ) ) );
gpVanillaPrecaches: list[str] = [];

def extract_mdl_sounds( modelPath ) -> list | None:

	sounds = []
	soundsTotal = [];

	try:

		with open( modelPath, 'rb' ) as f:

			data: bytes = f.read();

			if data.startswith( b'IDST' ):

				pattern = rb'[a-zA-Z0-9_\-\/]+\.(?:wav|ogg)';
				matches = re.findall(pattern, data);

				for match in matches:
					soundPath = match.decode( 'utf-8', errors='ignore' ).strip();
					soundPath = soundPath.lstrip('*)(!');
					if soundPath and soundPath not in soundsTotal:

						soundsTotal.append( soundPath );

						if soundPath in gpVanillaPrecaches:
							continue;

						# Remove this check to note sven vanilla sounds as well
						if os.path.exists( os.path.join( os.path.dirname( gpWorkspace ), "svencoop", "sound", soundPath ) ):
							gpVanillaPrecaches.append( soundPath );
							continue;

						sounds.append( soundPath );

	except Exception as e:
		print( f"Error {modelPath}: {e}");
		return None;

	if len(soundsTotal) <= 0:
		return None;

	return ( sounds, soundsTotal );

modelsDirectory = os.path.join( gpWorkspace, "models" );

gpResults: dict = {};
gpAllUniqueSounds: list[str] = [];

modelsDirectory: str = os.path.abspath( modelsDirectory );

for root, _, files in os.walk(modelsDirectory):
	for file in files:
		if file.lower().endswith( ".mdl" ):
			fullPathModel: str = os.path.join( root, file );
			sounds = extract_mdl_sounds( fullPathModel );

			if sounds is not None:
				relativePath: str = os.path.relpath( fullPathModel, gpWorkspace ).replace( "\\", "/" );
				gpResults[ relativePath ] = { "custom": sounds[0], "all": sounds[1] };
				for s in sounds[0]:
					if s not in gpAllUniqueSounds:
						gpAllUniqueSounds.append(s);
				for s in sounds[1]:
					if s not in gpAllUniqueSounds:
						gpAllUniqueSounds.append(s);

				print( f"{relativePath} -> {len(sounds)} sounds." );

print( f"{gpAllUniqueSounds} sounds in total in {len(gpResults)} models." );

outputJsonPath: str = os.path.join( os.path.dirname( __file__ ), "model_sound_event.json" );

with open( outputJsonPath, 'w', encoding='utf-8' ) as fStream:
	json.dump( gpResults, fStream, indent='	', ensure_ascii=False );
	print( f"Sounds written to \"{outputJsonPath}\"" );

outputJsonPath: str = os.path.join( os.path.dirname( __file__ ), "model_sound_event_precache.json" );

with open( outputJsonPath, 'w', encoding='utf-8' ) as fStream:
	json.dump( gpAllUniqueSounds, fStream, indent='	', ensure_ascii=False );
	print( f"Precaches written to \"{outputJsonPath}\"" );
