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
*/

#include "Classification"
#include "Hands"
#include "template"
#include "voice_profile"
#include "Character"

void PlayerSetClass( CBaseEntity@ activator, CBaseEntity@ caller, USE_TYPE use_type, float value ) // disable-line W118
{
	g_Characters.Get( cast<CBasePlayer@>( activator ) ).SetClass( Character::Classification( int( caller.pev.health ) ) );
}

final class ASPlayerCharactersConfig : IConfigurable
{
	weakref<Logger> m_Logger = Logger::Shared( "characters" );

	private
		bool m_forcepmodels;

	const bool get_ForcePlayerModels() const property
	{
		return this.m_forcepmodels;
	}

	const string& GetName() const override
	{
		return "characters";
	}

	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": false,
			"title": "Characters",
			"description": "Control player characters and their voice profiles.",
			"properties":
			{
				"forcepmodels":
				{
					"type": "boolean",
					"description": "Whatever player models are enforced."
				},
				"voice_profiles":
				{
					"type": "object",
					"description": "Named voice profiles referenced by playable characters.",
					"additionalProperties":
					{
						"type": "object",
						"unevaluatedProperties": true,
						"additionalProperties":
						{
							"type": "object",
							"unevaluatedProperties": false,
							"properties":
							{
								"sounds": { "type": "array", "items": { "type": "string" } },
								"cooldown": { "type": "number", "minimum": 0.1 },
								"volume": { "type": "number", "minimum": 0.1, "maximum": 1.0 }
							}
						}
					}
				},
				"models":
				{
					"type": "object",
					"description": "Playable character models.",
					"additionalProperties":
					{
						"type": "object",
						"unevaluatedProperties": false,
						"description": "Playable character definition",
						"properties":
						{
							"classify":
							{
								"type": "number",
								"description": "Classification used for the character, See: https://github.com/Sven-Community/map-bts-rc/wiki/characters#playable-characters",
								"minimum": 0,
								"maximum": 6
							},
							"hands":
							{
								"type": "number",
								"description": "View model hands used for the character, See: https://github.com/Sven-Community/map-bts-rc/wiki/characters#player-view-hands",
								"minimum": 0,
								"maximum": 9
							},
							"voice":
							{
								"type": "string",
								"description": "Name of a voice_profiles entry used by this character."
							},
							"pitch":
							{
								"type": "integer",
								"minimum": 1,
								"maximum": 255
							}
						}
					}
				}
			}
		}""";
	}

	Character@ Get( CBasePlayer@ player )
	{
		dictionary@ data = player.GetUserData();

		Character@ character;

		if( !data.get( "character", @character ) || character is null )
		{
			@character = Character( player );
			@data[ "character" ] = character;
		}

		return character;
	}

	void SetRandomClass( CBasePlayer@ player, array<Character::Classification>@ range )
	{
		this.Get( player ).SetClass( range[ Math.RandomLong( 0, range.length() - 1 ) ] );
	}

	bool Delete( CBasePlayer@ player )
	{
		return player.GetUserData().delete( "character" );
	}

	void Set( CBasePlayer@ player, Character::Classification classify )
	{
		this.Get( player ).SetClass( classify );
	}

	private
		dictionary m_voices;

	ASVoiceProfile@ GetVoiceProfile( const string&in name )
	{
		return cast<ASVoiceProfile@>( this.m_voices[name] );
	}

	array<array<Character::T@>> Templates( Character::Classification::__Size__ );
	array<uint> __LastSelectedTemplate__( Character::Classification::__Size__ );

	Character::T@ GetRandomTemplate( const Character::Classification&in classify )
	{
		array<Character::T@>@ templates = this.Templates[ int( classify ) ];
		uint size = templates.length();

		if( size == 1 )
			return templates[0];

		uint last = this.__LastSelectedTemplate__[ int( classify ) ] + 1;

		if( last >= size )
			last = 0;

		this.__LastSelectedTemplate__[ int( classify ) ] = last;

		return templates[last];
	}

	bool Register( meta_api::json::v2::json@ config ) override
	{
		this.m_forcepmodels = config.ValueOrDefault( "forcepmodels", true );

		// End of runtime updating,
		if( !g_MapConfig.MapLoading )
			return false;

		// Voices
		meta_api::json::v2::json@ voice_profiles = config[ "voice_profiles" ];
		uint voicesLength = voice_profiles.Length();

		for( uint ui = 0; ui < voicesLength; ui++ )
		{
			meta_api::json::v2::json@ profile = voice_profiles[ui];

			ASVoiceProfile@ voice = ASVoiceProfile( profile );
			@this.m_voices[ profile.Name ] = voice;
		}

		// characters
		meta_api::json::v2::json@ characters = config[ "models" ];
		uint charactersLength = characters.Length();

		for( uint ui = 0; ui < charactersLength; ui++ )
		{
			meta_api::json::v2::json@ character_data = characters[ui];
			Character::T@ characterTemplate = Character::T( character_data );
		}

		for( int i = Character::Classification::Unset + 1; i < Character::Classification::__Size__; i++ )
		{
			array<Character::T@>@ templates = this.Templates[i];

			if( templates.length() <= 0 )
			{
				if( m_Logger.get() !is null && m_Logger.get().critical.active )
					m_Logger.get().critical( "No characters registered at index class {}!", { Character::Classification::ToString( Character::Classification(i) ) } );
				int[]a(0);a[1];
			}

			// For randomization
			this.__LastSelectedTemplate__[i] = Math.RandomLong( 0, templates.length() - 1 );
		}

		g_ClassSelectionMenu.Text
			.ColorOrange()
			.Write( "Enter simulation as:" )
			.ColorGreen();

		g_ClassSelectionMenu.AddOption()
			.SetCallback( @TextMenu::v1::MenuOptionSelect( function( CBasePlayer@ player, TextMenu::v1::MenuOption@ option ) {
				g_Characters.Set( player, Character::Classification::Scientist );
			} ) ).Text.ColorWhite().Write( "Scientist" ).ColorGreen();

		g_ClassSelectionMenu.AddOption()
			.SetCallback( @TextMenu::v1::MenuOptionSelect( function( CBasePlayer@ player, TextMenu::v1::MenuOption@ option ) {
				g_Characters.Set( player, Character::Classification::Security );
			} ) ).Text.ColorCyan().Write( "Security" ).ColorGreen();

		g_ClassSelectionMenu.AddOption()
			.SetCallback( @TextMenu::v1::MenuOptionSelect( function( CBasePlayer@ player, TextMenu::v1::MenuOption@ option ) {
				g_Characters.Set( player, Character::Classification::Maintenance );
			} ) ).Text.ColorYellow().Write( "Maintenance" ).ColorGreen();

		g_ClassSelectionMenu.AddOption()
			.SetCallback( @TextMenu::v1::MenuOptionSelect( function( CBasePlayer@ player, TextMenu::v1::MenuOption@ option ) {
				g_Characters.Set( player, Character::Classification::Operative );
			} ) ).Text.ColorRed().Write( "Operative" ).ColorGray();

		return true;
	}
}

ASPlayerCharactersConfig g_Characters;
