/**
*   Copyright (c) 2026 Mikk155 and contributors of bts_rc
*
*   Permission is hereby granted, free of charge, to any person obtaining a copy
*   of this software to use, copy, modify, merge, publish, distribute, sublicense,
*   and/or sell copies of the Software under the following conditions:
*
*   A reference to the original project must be included in all copies or substantial
*   portions of the Software. This must include, at minimum, a URL to:
*   https://github.com/Sven-Community/map-bts-rc
*
*   The above copyright notice and this permission notice shall be included in all
*   copies of the Software when distributed as a whole.
*
*   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
**/

namespace Hooks
{
	HookReturnCode PlayerKilled( CBasePlayer@ player, CBaseEntity@ attacker, int gib )
	{
		if( player is null )
			return HOOK_CONTINUE;

		Handle@ handle = gpPlayerEntityListLaserSpots[ player ];

		if( handle !is null )
		{
			CBaseEntity@ handleEntity = handle.toEntity;

			if( handleEntity !is null )
			{
				handleEntity.pev.effects |= EF_NODRAW;
			}
		}

		@handle = gpPlayerEntityListFlashlightSpots[ player ];

		if( handle !is null )
		{
			CBaseEntity@ handleEntity = handle.toEntity;

			if( handleEntity !is null )
			{
				handleEntity.pev.effects |= EF_NODRAW;
			}
		}

		dictionary@ data = player.GetUserData();
		Character@ character = g_Characters.Get( player );

		if( gib != GIB_ALWAYS )
		{
			ASVoice@ voices = character.Voices.GetVoices( "killed" );

			if( voices !is null )
				voices.Play( player, data, character );
		}

		data.delete( "antidote" );

		return HOOK_CONTINUE;
	}
}
