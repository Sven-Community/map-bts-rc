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

/*
	Author: Mikk
	Help Support: SoloKiller
	Idea: AraseFiq
*/

final class ASVoice
{
	private
		string m_Type;

	private
		float m_Cooldown;

	float get_Cooldown() property
	{
		return this.m_Cooldown;
	}

	private
		float m_Volume;

	float get_Volume() property
	{
		return this.m_Volume;
	}

	private
		array<string>@ m_Voices;

	const array<string>@ get_Voices() property
	{
		return this.m_Voices;
	}

	ASVoice( const string&in label, float cooldown, float volume, array<string>@ sounds )
	{
		this.m_Type = "voice." + label;
		this.m_Cooldown = cooldown;
		this.m_Volume = volume;
		@this.m_Voices = sounds;

		const uint length = sounds.length();

		for( uint ui = 0; ui < length; ui++ )
		{
			string sound = sounds[ui];
			g_SoundSystem.PrecacheSound( sound );
		}
	}

	// Play a random voice from the list. returns false if couldn't play.
	bool Play( CBasePlayer@ player, dictionary@ data, Character@ character )
	{
		float nextVoice;

		if( data.get( this.m_Type, nextVoice ) && g_Engine.time < nextVoice )
			return false;

		if( this.m_Voices.length() <= 0 )
			return false;

		g_SoundSystem.PlaySound(
			player.edict(), CHAN_VOICE,
			this.m_Voices[ Math.RandomLong( 0, this.m_Voices.length() - 1 ) ],
			this.Volume,
			ATTN_NORM,
			0,
			character.VoicePitch,
			0,
			true,
			player.GetOrigin()
		);

		data[ this.m_Type ] = g_Engine.time + this.Cooldown;

		return true;
	}

	// Play a random voice from the list. returns false if couldn't play.
	bool Play( CBasePlayer@ player )
	{
		return this.Play( player, player.GetUserData(), g_Characters.Get( player ) );
	}
}

final class ASVoiceProfile
{
	private
		string m_Name;

	private
		dictionary m_Voices;

	ASVoiceProfile( meta_api::json::v2::json@ config )
	{
		this.m_Name = config.Name;

		const uint length = config.Length();

		for( uint ui = 0; ui < length; ui++ )
		{
			meta_api::json::v2::json@ voiceSettings = config[ui];

			meta_api::json::v2::json@ soundsObject = voiceSettings[ "sounds" ];
			const uint soundsLength = soundsObject.Length();
			array<string>@ sounds = {};

			for( uint ui2 = 0; ui2 < soundsLength; ui2++ )
			{
				sounds.insertLast( string( soundsObject[ui2] ) );
			}

			@this.m_Voices[ voiceSettings.Name ] = ASVoice(
				voiceSettings.Name,
				voiceSettings.ValueOrDefault( "cooldown", 0.1f, false, false ),
				voiceSettings.ValueOrDefault( "volume", 1.0f, false, false ),
				sounds
			);
		}
	}

	const string& get_Name() property
	{
		return this.m_Name;
	}

	ASVoice@ GetVoices( const string&in label )
	{
		ASVoice@ voices;

		if( this.m_Voices.get( label, @voices ) && voices !is null )
		{
			return voices;
		}

		return null;
	}
}
