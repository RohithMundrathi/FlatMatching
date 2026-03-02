import { LayoutDashboard, Building, Users, Settings, LogOut, Sparkles, X, UserCog, ShieldCheck, PieChart, FileText } from 'lucide-react'
import { Link, useLocation } from 'react-router-dom'
import { useAuth } from '@/contexts/auth-context'
import { useNavigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'

interface SidebarProps {
  isOpen?: boolean
  onClose?: () => void
}

export function Sidebar({ isOpen = true, onClose }: SidebarProps) {
  const location = useLocation()
  const { logout, isAdmin, agentRole } = useAuth()
  const navigate = useNavigate()
  const { t } = useTranslation()

  // Menu items - some are admin-only
  const menuItems = [
    { icon: LayoutDashboard, label: t('nav.dashboard'), href: '/dashboard', adminOnly: false },
    { icon: Building, label: t('nav.properties'), href: '/properties', adminOnly: false },
    { icon: Users, label: t('nav.leads'), href: '/leads', adminOnly: false },
    { icon: Sparkles, label: t('nav.matching'), href: '/matching', adminOnly: false },
    { icon: PieChart, label: t('nav.analytics'), href: '/analytics', adminOnly: false },
    { icon: FileText, label: t('nav.deals_closed'), href: '/deals', adminOnly: false },
    { icon: UserCog, label: t('nav.agents'), href: '/agents', adminOnly: true },
    { icon: Settings, label: t('nav.settings'), href: '/settings', adminOnly: false },
  ]

  // Filter menu items based on role
  const visibleItems = menuItems.filter(item => !item.adminOnly || isAdmin)

  const handleLogout = async () => {
    await logout()
    navigate('/auth/login')
  }

  const handleNavClick = () => {
    if (onClose) {
      onClose()
    }
  }

  return (
    <>
      {/* Mobile Overlay */}
      {isOpen && (
        <div
          className="fixed inset-0 bg-black/50 z-40 lg:hidden"
          onClick={onClose}
        />
      )}

      {/* Sidebar - Dark Theme */}
      <div
        className={`
          fixed lg:static inset-y-0 left-0 z-50
          w-72 lg:w-64 bg-[#1a1a2e] 
          flex flex-col transform transition-transform duration-300 ease-in-out
          ${isOpen ? 'translate-x-0' : '-translate-x-full lg:translate-x-0'}
        `}
      >
        {/* Logo */}
        <div className="p-6 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${isAdmin ? 'bg-amber-500' : 'bg-indigo-600'}`}>
              {isAdmin ? <ShieldCheck className="w-5 h-5 text-white" /> : <Building className="w-5 h-5 text-white" />}
            </div>
            <div>
              <p className="font-bold text-white text-base">ProAgent</p>
              <div className="flex items-center gap-2">
                <p className="text-xs text-slate-400">Real Estate</p>
                {isAdmin && (
                  <span className="px-1.5 py-0.5 text-[9px] font-bold rounded bg-amber-500/20 text-amber-400">
                    ADMIN
                  </span>
                )}
              </div>
            </div>
          </div>
          {/* Mobile Close Button */}
          <button
            onClick={onClose}
            className="lg:hidden p-2 hover:bg-white/10 rounded-lg transition-colors"
            aria-label="Close menu"
          >
            <X className="w-5 h-5 text-white" />
          </button>
        </div>

        {/* Navigation */}
        <nav className="flex-1 px-4 py-6 space-y-1 overflow-y-auto">
          {visibleItems.map((item) => {
            const Icon = item.icon
            const isActive = location.pathname.startsWith(item.href)
            return (
              <Link
                key={item.label}
                to={item.href}
                onClick={handleNavClick}
                className={`
                  w-full flex items-center gap-3 px-4 py-3.5 rounded-xl
                  text-sm font-medium transition-all duration-200
                  ${isActive
                    ? item.adminOnly && isAdmin
                      ? 'bg-amber-500 text-white'
                      : 'bg-indigo-600 text-white'
                    : 'text-slate-300 hover:bg-white/5 hover:text-white'
                  }
                `}
              >
                <Icon className="w-5 h-5" />
                <span>{item.label}</span>
                {item.adminOnly && (
                  <span className="ml-auto px-1.5 py-0.5 text-[9px] font-bold rounded bg-amber-500/20 text-amber-400">
                    ADMIN
                  </span>
                )}
              </Link>
            )
          })}
        </nav>

        {/* Logout */}
        <div className="p-4 mt-auto border-t border-white/10">
          <button
            onClick={handleLogout}
            className="w-full flex items-center gap-3 px-4 py-3.5 rounded-xl text-sm font-medium text-slate-300 hover:bg-white/5 hover:text-white transition-colors"
          >
            <LogOut className="w-5 h-5" />
            <span>{t('nav.logout')}</span>
          </button>
        </div>
      </div>
    </>
  )
}
