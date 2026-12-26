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

namespace Character
{
	// Players classification
	enum Classification
	{
		// Player not currently set to any class
		Unset = -1,
		Security = 0,
		Scientist,
		Maintenance,
		HEV,
		Hazard,
		Operative,
		// Just a end of enum for size reference.
		__Size__
	};

	namespace Classification
	{
		const string& ToString( const Classification classification )
		{
			switch( classification )
			{
				case Classification::Security:
					return "Security";
				case Classification::Scientist:
					return "Scientist";
				case Classification::Maintenance:
					return "Maintenance";
				case Classification::HEV:
					return "HEV";
				case Classification::Hazard:
					return "Hazard";
				case Classification::Operative:
					return "Operative";
				case Classification::Unset:
				default:
					return String::EMPTY_STRING;
			}
		}

		const string ToString( CBasePlayer@ player )
		{
			return ToString( g_Characters.Get( player ).Classify );
		}

		const string ToString( CBaseEntity@ player )
		{
			return ToString( g_Characters.Get( cast<CBasePlayer@>( player ) ).Classify );
		}

		const Classification FromString( string className )
		{
			if( className.IsEmpty() )
				return Classification::Unset;

			className.ToLowercase();

			if( className == "security" )
				return Classification::Security;

			if( className == "scientist" )
				return Classification::Scientist;

			if( className == "maintenance" )
				return Classification::Maintenance;

			if( className == "hev" )
				return Classification::HEV;

			if( className == "hazard" )
				return Classification::Hazard;

			if( className == "operative" )
				return Classification::Operative;

			return Classification::Unset;
		}
	}
}
