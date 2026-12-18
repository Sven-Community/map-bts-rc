import os;
import re;
from pathlib import Path;

EXTENSIONS = { ".ts", ".py", ".as", ".json" };
SKIP_DIR_NAMES = { ".git", "__pycache__", "node_modules", ".vite" };
LEADING_WHITESPACE = re.compile( rb"^[ \t]*" );
FOUR_SPACES = re.compile( rb" {4}" );
SUBMODULE_PATH = re.compile( r"^\s*path\s*=\s*(.+?)\s*$", re.MULTILINE );

def convertLine( line ):
	"""
		Convert four space groups in the leading indentation of one line.
	"""
	leading = LEADING_WHITESPACE.match( line ).group(0);
	converted = FOUR_SPACES.sub( b"\t", leading );

	if converted == leading:
		return line, 0;

	return converted + line[ len( leading ) : ], 1;


def convertFile( path ) -> int:
	"""
		Convert one file.
		Returns the number of converted lines.
	"""

	original = path.read_bytes();
	lines = original.splitlines( keepends=True );
	changed_lines = 0;

	for index, line in enumerate( lines ):
		lines[index], changed = convertLine( line );
		changed_lines += changed;

	if changed_lines == 0:
		return 0;

	path.write_bytes( b"".join(lines) );

	return changed_lines;


def iterFiles(root):
	"""
		Yield every target file below root, pruning ignored directories.
	"""
	for current, dirs, files in os.walk(root):
		dirs[:] = [name for name in dirs if name not in SKIP_DIR_NAMES]
		current_path = Path(current).resolve()

		for name in files:
			path = Path(current) / name

			if path.suffix.lower() in EXTENSIONS:
				yield path


def main():

	workspace = Path( __file__ ).resolve().parents[2]

	changed_files = 0
	changed_lines = 0

	for path in iterFiles( workspace ):

		lines = convertFile( path )

		if lines:

			changed_files += 1;
			changed_lines += lines;
			relative = path.relative_to( workspace ).as_posix();
			print( "{}: {} lines".format( relative, lines ) );

	print( "Changed {} files, {} lines".format( changed_files, changed_lines ) )

	return ( changed_files, changed_lines );

if __name__ == "__main__":
	main();
