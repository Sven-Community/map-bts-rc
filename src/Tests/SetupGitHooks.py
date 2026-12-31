'''
### **Purpose:**

Ensure the repository pre-commit hook is configured locally when it is not registered.
'''

from pathlib import Path;
from subprocess import run, PIPE, STDOUT;

from Tests.Base import *;

class SetupGitHooks( IBuilder ):

	def ShouldBuild( self ) -> bool:
		return Builder.Type() == BuildType.Local;

	def Build( self ) -> bool:

		hooksPath = Path( Builder.Workspace(), ".githooks" );

		if not hooksPath.exists():
			self.Log( "Hooks path not found: {}", hooksPath.relative_to( Builder.Workspace() ).as_posix() );
			return False;

		result = run(
			[ "git", "config", "--get", "core.hooksPath" ],
			cwd=Builder.Workspace(),
			check=False,
			stdout=PIPE,
			stderr=STDOUT,
			text=True,
		);

		current = ( result.stdout or "" ).strip().replace( "\\", "/" );

		if current == ".githooks":
			self.Log( "Git hooks already configured." );
			return True;

		if current:
			# Default hooks dir (sometimes explicitly set) with no custom pre-commit: switch to the repo's versioned hooks.
			defaultHooks = current in ( ".git/hooks", "hooks" );
			preCommitHook = Path( Builder.Workspace(), ".git", "hooks", "pre-commit" );
			hasCustomHook = preCommitHook.exists() and current in ( ".git/hooks", "hooks" );

			if not ( defaultHooks and not hasCustomHook ):
				self.Log( "Git hooks path already set to \"{}\"; leaving it unchanged.", current );
				return True;

			self.Log( "Git hooks path is set to default \"{}\" with no pre-commit hook; switching to .githooks.", current );

		setResult = run(
			[ "git", "config", "core.hooksPath", ".githooks" ],
			cwd=Builder.Workspace(),
			check=False,
			stdout=PIPE,
			stderr=STDOUT,
			text=True,
		);

		if setResult.returncode != 0:
			output = ( setResult.stdout or "" ).strip();
			if output:
				self.Log( "Failed to configure git hooks: {}", output );
			else:
				self.Log( "Failed to configure git hooks." );
			return False;

		self.Log( "Configured git hooks path to .githooks." );
		return True;

SetupGitHooks();
