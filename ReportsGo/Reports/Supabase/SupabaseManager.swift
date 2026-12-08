//
//  SupabaseManager.swift
//  ReportsGo
//
//  Created by Emmanuel Pacheco on 07/12/26.
//

import Foundation
import Supabase

/// Cliente único de Supabase para toda la app.
/// La URL es del proyecto ReportsGo (fshzubgifiqtncrotsaj).
/// La anon key la pegas tú en este archivo: Dashboard de Supabase
/// → Settings → API → Project API keys → anon public.
/// Es la llave pública del cliente, diseñada para ir en la app;
/// nunca pegues aquí la service_role key.
final class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        client = SupabaseClient(
            supabaseURL: URL(string: "https://fshzubgifiqtncrotsaj.supabase.co")!,
            supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZzaHp1YmdpZmlxdG5jcm90c2FqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTIxODMxNjQsImV4cCI6MjEwNzc1OTE2NH0.Nl8TFjI531KZGXETAQjggB7ygl9ZsGiHkq4jG0pwFCI"
        )
    }
}


