/******************************************************************************
               __               ____                __
              / /   ___  ____ _/ __/_____________ _/ /__
             / /   / _ \/ __ `/ /_/ ___/ ___/ __ `/ / _ \
            / /___/  __/ /_/ / __(__  ) /__/ /_/ / /  __/
           /_____/\___/\__,_/_/ /____/\___/\__,_/_/\___/

   (C)opyright 2025, Leafscale, LLC -  https://www.leafscale.com

   Project: Varel Web Framework
  Filename: cli/crypto_utils.v
   Authors: Chris Tusa <chris.tusa@leafscale.com>
   License: MIT
Description: Cryptographic utility functions for CLI

******************************************************************************/

module cli

import crypto.rand
import encoding.hex

// Generate a cryptographically secure random secret key
pub fn generate_secret_key(length int) !string {
	bytes := rand.bytes(length)!
	return hex.encode(bytes)
}
