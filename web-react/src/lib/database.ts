export interface Agent {
  id: string
  email: string
  name: string
  phone: string | null
  commission_rate: number
  status: 'active' | 'inactive' | 'suspended'
  metadata: Record<string, any>
  created_at: string
  updated_at: string
  created_by: string | null
}

export interface Flat {
  id: string
  agent_id?: string
  flat_no: string
  bhk_type: number
  rent: number
  sft: number
  facing: 'N' | 'S' | 'E' | 'W' | 'NE' | 'NW' | 'SE' | 'SW' | null
  location: string
  address: string | null
  community_name?: string | null
  amenities: string[] | null
  photos_url: string[] | null
  available: boolean
  notes: string | null
  metadata: Record<string, any>
  created_at: string
  updated_at: string
  floor?: 'lower' | 'middle' | 'upper' | null
  available_from?: string | null
  furnishing_type?: string | null
  agent?: string | null
  Balconies?: number | null
}

export interface Tenant {
  id: string
  agent_id?: string
  name: string
  phone: string | null
  email: string | null
  occupation: string | null
  bhk_type: number
  budget_min: number
  budget_max: number
  sft_min: number
  facing: string | null
  preferred_locations: string[] | null
  move_in_date: string | null
  family_size: number | null
  pet_friendly: boolean
  notes: string | null
  metadata: Record<string, any>
  created_at: string
  updated_at: string
  tenant_type?: string | null
  flat_type?: string | null
  balconies?: number | null
  preferred_floor?: 'lower' | 'middle' | 'upper' | null
  furnishing_status?: string | null
  furnishing_type?: string | null
  status?: string | null
}

export interface MatchResult {
  id: string
  tenant_id: string
  flat_id: string
  match_score: number
  match_color: 'green' | 'yellow' | 'red'
  breakdown: Record<string, any>
  calculated_at: string
  expires_at: string
}

export interface DashboardStats {
  id: string
  name: string
  email: string
  total_flats: number
  available_flats: number
  total_tenants: number
  active_tenants: number
  total_matches: number
  high_matches: number
  medium_matches: number
  green_matches?: number
  yellow_matches?: number
  red_matches?: number
  avg_match_score?: number
}

export interface DealClosure {
  id: string
  agent_id: string
  property_id?: string | null
  tenant_id?: string | null
  tenant_name?: string | null
  property_info?: string | null
  bhk_type: string
  furnishing_type: 'fully' | 'semi' | 'unfurnished'
  location: string
  rent_amount: number
  property_size?: number | null
  deal_status: 'closed' | 'not_closed'
  deal_type: 'property_rented' | 'tenant_matched'
  deal_closed_date: string
  deal_month: number
  deal_year: number
  recorded_at: string
  created_at: string
  updated_at: string
}

export interface MonthlyAnalytics {
  id: string
  agent_id: string
  month: number
  year: number
  total_deals_closed: number
  total_deals_not_closed: number
  total_revenue: number
  avg_rent: number
  bhk_1_count: number
  bhk_2_count: number
  bhk_3_count: number
  bhk_4_plus_count: number
  fully_furnished_count: number
  semi_furnished_count: number
  unfurnished_count: number
  top_bhk_furnishing_combos: Array<{
    combination: string
    count: number
    avgRent: number
  }> | null
  top_locations: Array<{
    location: string
    count: number
  }> | null
  last_updated: string
}

