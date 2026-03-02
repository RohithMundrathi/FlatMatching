import { useState, useEffect } from 'react'
import { AppLayout } from '@/components/AppLayout'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { useAuth } from '@/contexts/auth-context'
import { supabase } from '@/lib/supabase'
import { User, Lock, Palette, HelpCircle, LogOut, ChevronRight, Moon, Sun, Loader2, Check, Link2, Copy, Building, Users, ExternalLink, QrCode } from 'lucide-react'
import toast from 'react-hot-toast'
import { useNavigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { Globe } from 'lucide-react'

type SectionId = 'profile' | 'security' | 'appearance' | 'intake-links' | 'help' | 'gst' | null

interface AgentData {
  id: string
  name: string
  email: string
  phone: string | null
  role: string
  metadata?: {
    gst_details?: {
      gst_number: string
      company_name: string
      company_address: string
      state_code: string
      is_gst_enabled: boolean
    }
  }
}

const SETTINGS_SECTIONS = [
  { id: 'profile' as const, icon: User, label: 'Profile Settings', description: 'Update your personal information' },
  { id: 'gst' as const, icon: Building, label: 'GST Settings', description: 'Tax and invoice details' },
  { id: 'intake-links' as const, icon: Link2, label: 'Intake Links', description: 'Share forms with owners & tenants' },
  { id: 'security' as const, icon: Lock, label: 'Security', description: 'Password and authentication' },
  { id: 'appearance' as const, icon: Palette, label: 'Appearance', description: 'Theme and display settings' },
  { id: 'help' as const, icon: HelpCircle, label: 'Help & Support', description: 'Get help and contact support' },
]

export function SettingsPage() {
  const { t, i18n } = useTranslation()
  const { agentId, agentEmail, logout, refreshUser } = useAuth()
  const navigate = useNavigate()
  const [activeSection, setActiveSection] = useState<SectionId>(null)
  const [isDarkMode, setIsDarkMode] = useState(false)

  // Agent data from database
  const [agentData, setAgentData] = useState<AgentData | null>(null)
  const [isLoadingAgent, setIsLoadingAgent] = useState(true)

  // Form states
  const [profileForm, setProfileForm] = useState({ name: '', phone: '' })
  const [isSavingProfile, setIsSavingProfile] = useState(false)

  const [gstForm, setGstForm] = useState({
    gst_number: '',
    company_name: '',
    company_address: '',
    state_code: '',
    is_gst_enabled: false,
  })
  const [isSavingGst, setIsSavingGst] = useState(false)

  const [passwordForm, setPasswordForm] = useState({ current: '', new: '', confirm: '' })
  const [isSavingPassword, setIsSavingPassword] = useState(false)

  // Fetch agent data from database
  useEffect(() => {
    const fetchAgentData = async () => {
      if (!agentId) return

      try {
        setIsLoadingAgent(true)
        const { data, error } = await supabase
          .from('agents')
          .select('id, name, email, phone, role, metadata')
          .eq('id', agentId)
          .single()

        if (error) throw error

        if (data) {
          setAgentData(data)
          setProfileForm({
            name: data.name || '',
            phone: data.phone || '',
          })

          if (data.metadata?.gst_details) {
            setGstForm({
              gst_number: data.metadata.gst_details.gst_number || '',
              company_name: data.metadata.gst_details.company_name || '',
              company_address: data.metadata.gst_details.company_address || '',
              state_code: data.metadata.gst_details.state_code || '',
              is_gst_enabled: !!data.metadata.gst_details.is_gst_enabled,
            })
          }
        }
      } catch (err) {
        console.error('Failed to fetch agent data:', err)
        toast.error('Failed to load profile')
      } finally {
        setIsLoadingAgent(false)
      }
    }

    fetchAgentData()
  }, [agentId])

  const handleLogout = async () => {
    await logout()
    navigate('/auth/login')
    toast.success('Logged out successfully')
  }

  // Save profile changes
  const handleSaveProfile = async () => {
    if (!agentId) return

    if (!profileForm.name.trim()) {
      toast.error('Name is required')
      return
    }

    try {
      setIsSavingProfile(true)

      const { error } = await supabase
        .from('agents')
        .update({
          name: profileForm.name.trim(),
          phone: profileForm.phone.trim() || null,
        })
        .eq('id', agentId)

      if (error) throw error

      // Update local state
      setAgentData(prev => prev ? { ...prev, name: profileForm.name.trim(), phone: profileForm.phone.trim() || null } : null)

      // Refresh auth context to update header
      await refreshUser()

      toast.success('Profile updated successfully')
    } catch (err) {
      console.error('Failed to update profile:', err)
      toast.error('Failed to update profile')
    } finally {
      setIsSavingProfile(false)
    }
  }

  // Save GST settings
  const handleSaveGst = async () => {
    if (!agentId) return

    try {
      setIsSavingGst(true)

      const updatedMetadata = {
        ...(agentData?.metadata || {}),
        gst_details: {
          ...gstForm
        }
      }

      const { error } = await supabase
        .from('agents')
        .update({
          metadata: updatedMetadata
        })
        .eq('id', agentId)

      if (error) throw error

      setAgentData(prev => prev ? { ...prev, metadata: updatedMetadata } : null)
      toast.success('GST settings updated successfully')
    } catch (err) {
      console.error('Failed to update GST settings:', err)
      toast.error('Failed to update GST settings')
    } finally {
      setIsSavingGst(false)
    }
  }

  // Change password
  const handleChangePassword = async () => {
    if (!passwordForm.current || !passwordForm.new || !passwordForm.confirm) {
      toast.error('All password fields are required')
      return
    }

    if (passwordForm.new.length < 6) {
      toast.error('New password must be at least 6 characters')
      return
    }

    if (passwordForm.new !== passwordForm.confirm) {
      toast.error('New passwords do not match')
      return
    }

    try {
      setIsSavingPassword(true)

      const { error } = await supabase.auth.updateUser({
        password: passwordForm.new
      })

      if (error) throw error

      setPasswordForm({ current: '', new: '', confirm: '' })
      toast.success('Password updated successfully')
    } catch (err: any) {
      console.error('Failed to update password:', err)
      toast.error(err.message || 'Failed to update password')
    } finally {
      setIsSavingPassword(false)
    }
  }

  // Toggle component
  const Toggle = ({ enabled, onToggle }: { enabled: boolean; onToggle: () => void }) => (
    <button
      type="button"
      onClick={onToggle}
      className={`w-12 h-7 rounded-full transition-colors ${enabled ? 'bg-indigo-600' : 'bg-slate-300'}`}
    >
      <div className={`w-5 h-5 bg-white rounded-full shadow transition-transform ${enabled ? 'translate-x-6' : 'translate-x-1'}`} />
    </button>
  )

  // Section content renderer
  const renderContent = () => {
    switch (activeSection) {
      case 'profile':
        return (
          <div className="space-y-5">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Full Name *</label>
              <Input
                value={profileForm.name}
                onChange={(e) => setProfileForm(prev => ({ ...prev, name: e.target.value }))}
                placeholder="Enter your name"
                className="h-12 bg-slate-50"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Email</label>
              <Input
                type="email"
                value={agentData?.email || agentEmail || ''}
                className="h-12 bg-slate-100 text-slate-500"
                disabled
              />
              <p className="text-xs text-slate-500 mt-1">Email cannot be changed</p>
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Phone Number</label>
              <Input
                type="tel"
                value={profileForm.phone}
                onChange={(e) => setProfileForm(prev => ({ ...prev, phone: e.target.value }))}
                placeholder="+91 98765 43210"
                className="h-12 bg-slate-50"
              />
            </div>
            <Button
              onClick={handleSaveProfile}
              disabled={isSavingProfile}
              className="w-full h-12 bg-indigo-600 hover:bg-indigo-700"
            >
              {isSavingProfile ? (
                <Loader2 className="w-5 h-5 animate-spin" />
              ) : (
                <>
                  <Check className="w-4 h-4 mr-2" />
                  Save Changes
                </>
              )}
            </Button>
          </div>
        )

      case 'gst':
        return (
          <div className="space-y-5">
            <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
              <div>
                <p className="font-medium text-slate-900">Enable GST Invoicing</p>
                <p className="text-sm text-slate-500">Enable GST and tax details for your invoices</p>
              </div>
              <Toggle
                enabled={gstForm.is_gst_enabled}
                onToggle={() => setGstForm(prev => ({ ...prev, is_gst_enabled: !prev.is_gst_enabled }))}
              />
            </div>

            {gstForm.is_gst_enabled && (
              <div className="space-y-5 animate-in slide-in-from-top-2 duration-300">
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Company Name *</label>
                  <Input
                    value={gstForm.company_name}
                    onChange={(e) => setGstForm(prev => ({ ...prev, company_name: e.target.value }))}
                    placeholder="Enter legal company name"
                    className="h-12 bg-slate-50"
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">GST Number *</label>
                  <Input
                    value={gstForm.gst_number}
                    onChange={(e) => setGstForm(prev => ({ ...prev, gst_number: e.target.value.toUpperCase() }))}
                    placeholder="27AAAAA0000A1Z5"
                    className="h-12 bg-slate-50"
                  />
                </div>
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">State Code *</label>
                    <Input
                      value={gstForm.state_code}
                      onChange={(e) => setGstForm(prev => ({ ...prev, state_code: e.target.value }))}
                      placeholder="e.g. 27"
                      className="h-12 bg-slate-50"
                    />
                  </div>
                </div>
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-2">Company Address *</label>
                  <textarea
                    value={gstForm.company_address}
                    onChange={(e) => setGstForm(prev => ({ ...prev, company_address: e.target.value }))}
                    placeholder="Full business address"
                    rows={3}
                    className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-none"
                  />
                </div>
              </div>
            )}

            <Button
              onClick={handleSaveGst}
              disabled={isSavingGst}
              className="w-full h-12 bg-indigo-600 hover:bg-indigo-700"
            >
              {isSavingGst ? (
                <Loader2 className="w-5 h-5 animate-spin" />
              ) : (
                <>
                  <Check className="w-4 h-4 mr-2" />
                  Save GST Settings
                </>
              )}
            </Button>
          </div>
        )


      case 'security':
        return (
          <div className="space-y-5">
            <div className="p-4 bg-amber-50 rounded-xl border border-amber-200">
              <p className="text-sm text-amber-700">
                For security, we'll send a confirmation email after password change.
              </p>
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Current Password</label>
              <Input
                type="password"
                value={passwordForm.current}
                onChange={(e) => setPasswordForm(prev => ({ ...prev, current: e.target.value }))}
                placeholder="••••••••"
                className="h-12 bg-slate-50"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">New Password</label>
              <Input
                type="password"
                value={passwordForm.new}
                onChange={(e) => setPasswordForm(prev => ({ ...prev, new: e.target.value }))}
                placeholder="••••••••"
                className="h-12 bg-slate-50"
              />
              <p className="text-xs text-slate-500 mt-1">Minimum 6 characters</p>
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Confirm New Password</label>
              <Input
                type="password"
                value={passwordForm.confirm}
                onChange={(e) => setPasswordForm(prev => ({ ...prev, confirm: e.target.value }))}
                placeholder="••••••••"
                className="h-12 bg-slate-50"
              />
            </div>
            <Button
              onClick={handleChangePassword}
              disabled={isSavingPassword}
              className="w-full h-12 bg-indigo-600 hover:bg-indigo-700"
            >
              {isSavingPassword ? (
                <Loader2 className="w-5 h-5 animate-spin" />
              ) : (
                'Update Password'
              )}
            </Button>
          </div>
        )

      case 'intake-links':
        const baseUrl = window.location.origin
        const ownerLink = `${baseUrl}/form/owner/${agentId}`
        const tenantLink = `${baseUrl}/form/tenant/${agentId}`

        const copyToClipboard = async (link: string, type: string) => {
          try {
            await navigator.clipboard.writeText(link)
            toast.success(`${type} link copied!`, {
              duration: 2000,
              icon: '📋',
              style: { background: '#10b981', color: '#fff' },
            })
          } catch {
            toast.error('Failed to copy link')
          }
        }

        return (
          <div className="space-y-6">
            {/* Description */}
            <div className="p-4 bg-indigo-50 rounded-xl border border-indigo-200">
              <p className="text-sm text-indigo-700">
                Share these links with property owners and tenants. When they submit their details, the data will be automatically added to your dashboard.
              </p>
            </div>

            {/* Owner Form Link */}
            <div className="bg-emerald-50 rounded-xl border border-emerald-200 overflow-hidden">
              <div className="p-4 border-b border-emerald-200 flex items-center gap-3">
                <div className="w-10 h-10 bg-emerald-600 rounded-lg flex items-center justify-center">
                  <Building className="w-5 h-5 text-white" />
                </div>
                <div>
                  <h3 className="font-semibold text-slate-900">Property Owner Form</h3>
                  <p className="text-sm text-slate-500">For owners to list their properties</p>
                </div>
              </div>
              <div className="p-4">
                <div className="flex gap-2">
                  <Input
                    value={ownerLink}
                    readOnly
                    className="bg-white text-sm font-mono"
                  />
                  <Button
                    onClick={() => copyToClipboard(ownerLink, 'Owner form')}
                    className="gap-2 bg-emerald-600 hover:bg-emerald-700 shrink-0"
                  >
                    <Copy className="w-4 h-4" />
                    Copy
                  </Button>
                </div>
                <div className="flex gap-2 mt-3">
                  <a
                    href={ownerLink}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-sm text-emerald-700 hover:text-emerald-800 flex items-center gap-1"
                  >
                    <ExternalLink className="w-3 h-3" />
                    Preview form
                  </a>
                </div>
              </div>
            </div>

            {/* Tenant Form Link */}
            <div className="bg-indigo-50 rounded-xl border border-indigo-200 overflow-hidden">
              <div className="p-4 border-b border-indigo-200 flex items-center gap-3">
                <div className="w-10 h-10 bg-indigo-600 rounded-lg flex items-center justify-center">
                  <Users className="w-5 h-5 text-white" />
                </div>
                <div>
                  <h3 className="font-semibold text-slate-900">Tenant Requirement Form</h3>
                  <p className="text-sm text-slate-500">For tenants looking for properties</p>
                </div>
              </div>
              <div className="p-4">
                <div className="flex gap-2">
                  <Input
                    value={tenantLink}
                    readOnly
                    className="bg-white text-sm font-mono"
                  />
                  <Button
                    onClick={() => copyToClipboard(tenantLink, 'Tenant form')}
                    className="gap-2 bg-indigo-600 hover:bg-indigo-700 shrink-0"
                  >
                    <Copy className="w-4 h-4" />
                    Copy
                  </Button>
                </div>
                <div className="flex gap-2 mt-3">
                  <a
                    href={tenantLink}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-sm text-indigo-700 hover:text-indigo-800 flex items-center gap-1"
                  >
                    <ExternalLink className="w-3 h-3" />
                    Preview form
                  </a>
                </div>
              </div>
            </div>

            {/* Usage Tips */}
            <div className="bg-slate-50 rounded-xl p-4 border border-slate-200">
              <h4 className="font-medium text-slate-900 mb-2">💡 Tips</h4>
              <ul className="text-sm text-slate-600 space-y-1">
                <li>• Share the Owner form with property owners to collect listings</li>
                <li>• Share the Tenant form with people looking for rentals</li>
                <li>• All submissions appear automatically in your Properties or Leads pages</li>
                <li>• Matches are calculated automatically after each submission</li>
              </ul>
            </div>
          </div>
        )

      case 'appearance':
        return (
          <div className="space-y-4">
            <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
              <div className="flex items-center gap-3">
                <Globe className="w-5 h-5 text-indigo-600" />
                <div>
                  <p className="font-medium text-slate-900">{t('settings.language')}</p>
                  <p className="text-sm text-slate-500">{t('settings.select_language')}</p>
                </div>
              </div>
              <select
                value={i18n.language}
                onChange={(e) => i18n.changeLanguage(e.target.value)}
                className="bg-white border border-slate-200 text-slate-900 text-sm rounded-lg focus:ring-indigo-500 focus:border-indigo-500 block p-2.5"
              >
                <option value="en">English</option>
                <option value="hi">हिंदी (Hindi)</option>
                <option value="te">తెలుగు (Telugu)</option>
              </select>
            </div>

            <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
              <div className="flex items-center gap-3">
                {isDarkMode ? <Moon className="w-5 h-5 text-slate-600" /> : <Sun className="w-5 h-5 text-amber-500" />}
                <div>
                  <p className="font-medium text-slate-900">{t('settings.dark_mode')}</p>
                  <p className="text-sm text-slate-500">Switch between light and dark theme</p>
                </div>
              </div>
              <Toggle enabled={isDarkMode} onToggle={() => setIsDarkMode(!isDarkMode)} />
            </div>
          </div>
        )

      case 'help':
        return (
          <div className="space-y-3">
            {[
              { label: 'Documentation', desc: 'Learn how to use the platform', href: '#' },
              { label: 'FAQs', desc: 'Frequently asked questions', href: '#' },
              { label: 'Contact Support', desc: 'Get help from our team', href: 'mailto:support@proagent.com' },
              { label: 'Report a Bug', desc: 'Let us know about issues', href: '#' },
            ].map((item, i) => (
              <a
                key={i}
                href={item.href}
                className="w-full flex items-center justify-between p-4 bg-slate-50 rounded-xl hover:bg-slate-100 transition-colors text-left"
              >
                <div>
                  <p className="font-medium text-slate-900">{item.label}</p>
                  <p className="text-sm text-slate-500">{item.desc}</p>
                </div>
                <ChevronRight className="w-5 h-5 text-slate-400" />
              </a>
            ))}

            <div className="pt-4 border-t border-slate-200">
              <p className="text-sm text-slate-500 text-center">
                Need immediate help? Email us at{' '}
                <a href="mailto:support@proagent.com" className="text-indigo-600 hover:underline">
                  support@proagent.com
                </a>
              </p>
            </div>
          </div>
        )

      default:
        return null
    }
  }

  const initials = (agentData?.name || 'U').split(' ').map(n => n[0]).join('').toUpperCase().slice(0, 2)

  if (isLoadingAgent) {
    return (
      <AppLayout title="Settings">
        <div className="flex items-center justify-center h-full">
          <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
        </div>
      </AppLayout>
    )
  }

  return (
    <AppLayout title="Settings">
      <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
        {/* Header */}
        <div className="mb-6">
          <h1 className="text-2xl sm:text-3xl font-bold text-slate-900">Settings</h1>
          <p className="text-sm text-slate-500 mt-1">Manage your account and preferences</p>
        </div>

        {/* Profile Card */}
        <div className="bg-white rounded-xl p-4 sm:p-5 mb-6 shadow-sm border border-slate-200">
          <div className="flex items-center gap-4">
            <div className={`w-14 h-14 rounded-xl flex items-center justify-center text-white font-bold text-xl ${agentData?.role === 'admin' ? 'bg-amber-500' : 'bg-indigo-500'
              }`}>
              {initials}
            </div>
            <div className="flex-1 min-w-0">
              <h2 className="font-bold text-slate-900 text-lg truncate">{agentData?.name || 'User'}</h2>
              <p className="text-sm text-slate-500 truncate">{agentData?.email || agentEmail}</p>
              {agentData?.phone && (
                <p className="text-sm text-slate-400 truncate">{agentData.phone}</p>
              )}
            </div>
          </div>
        </div>

        {/* Content */}
        {activeSection ? (
          <div className="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
            <div className="p-4 sm:p-5 border-b border-slate-200 flex items-center gap-3">
              <button
                onClick={() => setActiveSection(null)}
                className="p-2 hover:bg-slate-100 rounded-lg transition-colors -ml-2"
              >
                <ChevronRight className="w-5 h-5 text-slate-400 rotate-180" />
              </button>
              <h2 className="font-bold text-slate-900">
                {SETTINGS_SECTIONS.find(s => s.id === activeSection)?.label}
              </h2>
            </div>
            <div className="p-4 sm:p-5">{renderContent()}</div>
          </div>
        ) : (
          <div className="space-y-3">
            {SETTINGS_SECTIONS.map((section) => (
              <button
                key={section.id}
                onClick={() => setActiveSection(section.id)}
                className="w-full bg-white rounded-xl p-4 shadow-sm border border-slate-200 hover:shadow-md hover:border-slate-300 transition-all flex items-center gap-4 text-left"
              >
                <div className="w-11 h-11 bg-indigo-50 rounded-xl flex items-center justify-center flex-shrink-0">
                  <section.icon className="w-5 h-5 text-indigo-600" />
                </div>
                <div className="flex-1 min-w-0">
                  <h3 className="font-semibold text-slate-900">{section.label}</h3>
                  <p className="text-sm text-slate-500 truncate">{section.description}</p>
                </div>
                <ChevronRight className="w-5 h-5 text-slate-300 flex-shrink-0" />
              </button>
            ))}

            {/* Logout */}
            <button
              onClick={handleLogout}
              className="w-full bg-white rounded-xl p-4 shadow-sm border border-red-200 hover:bg-red-50 transition-all flex items-center gap-4 text-left mt-6"
            >
              <div className="w-11 h-11 bg-red-50 rounded-xl flex items-center justify-center flex-shrink-0">
                <LogOut className="w-5 h-5 text-red-600" />
              </div>
              <div className="flex-1">
                <h3 className="font-semibold text-red-600">Log Out</h3>
                <p className="text-sm text-red-400">Sign out of your account</p>
              </div>
            </button>
          </div>
        )}

        <p className="text-center text-xs text-slate-400 mt-8">
          ProAgent v1.0.0
        </p>
      </div>
    </AppLayout>
  )
}
