---
name: Proton Admin
colors:
  surface: '#f7f9fb'
  surface-dim: '#d8dadc'
  surface-bright: '#f7f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#eceef0'
  surface-container-high: '#e6e8ea'
  surface-container-highest: '#e0e3e5'
  on-surface: '#191c1e'
  on-surface-variant: '#45464d'
  inverse-surface: '#2d3133'
  inverse-on-surface: '#eff1f3'
  outline: '#76777d'
  outline-variant: '#c6c6cd'
  surface-tint: '#565e74'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#131b2e'
  on-primary-container: '#7c839b'
  inverse-primary: '#bec6e0'
  secondary: '#0058be'
  on-secondary: '#ffffff'
  secondary-container: '#2170e4'
  on-secondary-container: '#fefcff'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#0b1c30'
  on-tertiary-container: '#75859d'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dae2fd'
  primary-fixed-dim: '#bec6e0'
  on-primary-fixed: '#131b2e'
  on-primary-fixed-variant: '#3f465c'
  secondary-fixed: '#d8e2ff'
  secondary-fixed-dim: '#adc6ff'
  on-secondary-fixed: '#001a42'
  on-secondary-fixed-variant: '#004395'
  tertiary-fixed: '#d3e4fe'
  tertiary-fixed-dim: '#b7c8e1'
  on-tertiary-fixed: '#0b1c30'
  on-tertiary-fixed-variant: '#38485d'
  background: '#f7f9fb'
  on-background: '#191c1e'
  surface-variant: '#e0e3e5'
typography:
  headline-lg:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.05em
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  margin-mobile: 1rem
  gutter-md: 1rem
  stack-sm: 0.5rem
  stack-md: 1rem
  stack-lg: 1.5rem
  inset-card: 1rem
---

## Brand & Style

The design system is rooted in **Corporate Modernism**, prioritizing utility, security, and administrative efficiency. It is designed for high-stakes environments where data clarity and user oversight are paramount. 

The visual language is characterized by a "density with breathing room" approach—information is packed efficiently but separated by strict logical grouping and generous whitespace to prevent cognitive overload. The aesthetic is clean and professional, evoking a sense of reliability and architectural stability. The UI avoids unnecessary decorative elements, favoring structural alignment and subtle tonal shifts to communicate hierarchy.

**Target Audience:** IT Administrators, HR Managers, and Security Officers.
**Emotional Response:** Competence, control, security, and professional focus.

## Colors

The palette is built on a foundation of **Deep Slate and Electric Blue**. 

- **Primary (#0F172A):** A dark, authoritative slate used for high-level navigation, headers, and primary text to instill a sense of security.
- **Secondary (#3B82F6):** A vibrant blue used exclusively for interactive elements, primary actions, and "active" states.
- **Tertiary (#64748B):** A muted slate used for secondary information, borders, and inactive icons.
- **Neutral (#F8FAFC):** A crisp, cool white-grey for background surfaces to reduce eye strain during long administrative sessions.

Status colors follow standard conventions but are desaturated to match the professional tone:
- **Success:** Emerald 600
- **Warning:** Amber 500
- **Error:** Rose 600

## Typography

The design system utilizes **Inter** exclusively to leverage its exceptional legibility in data-dense mobile environments. 

- **Headlines:** Use tight letter-spacing and bold weights to anchor pages. 
- **Data Display:** Numerical data and user IDs should use `body-md` with a slightly increased weight (500) for better scannability.
- **Labels:** Uppercase labels are used for section headers within cards and form field titles to create a clear distinction from user-generated content.
- **Accessibility:** All body text maintains a minimum 4.5:1 contrast ratio against backgrounds.

## Layout & Spacing

This design system employs a **Fluid Vertical Stack** model optimized for one-handed mobile use. 

- **Grid:** A standard 4-column mobile grid with 16px (1rem) side margins.
- **Rhythm:** An 8px linear scale is used for all spacing. 
- **Verticality:** Content is organized in "Logical Blocks" separated by `stack-lg` (24px). Elements within a block (like a label and its input) use `stack-sm` (8px).
- **Safe Areas:** Ensure all primary actions (Floating Action Buttons or Bottom Sheets) are placed within the thumb-reach zone (bottom 30% of the screen).

## Elevation & Depth

Hierarchy is communicated through **Tonal Layering** rather than heavy shadows. 

1. **Base Level:** Neutral (#F8FAFC) background.
2. **Surface Level:** Pure white (#FFFFFF) cards or containers with a very fine 1px border (#E2E8F0).
3. **Interactive Level:** Subtle, highly diffused shadows (Y: 2px, Blur: 4px, Opacity: 4%) are reserved for active cards or floating elements to indicate they can be moved or tapped.
4. **Overlay Level:** Modal sheets use a 40% opacity Slate-900 backdrop to focus the user on critical administrative tasks.

## Shapes

The shape language is **Soft and Precise**. 

A base radius of 4px (`rounded`) is applied to inputs, buttons, and small UI components to maintain a disciplined, professional look. Larger containers like cards use 8px (`rounded-lg`) to provide a subtle visual softening that prevents the UI from feeling overly "sharp" or aggressive. 

Circle crops are used exclusively for User Avatars to provide a clear organic contrast against the geometric UI elements.

## Components

- **Buttons:** 
  - *Primary:* Solid Slate-900 with white text. 44px minimum height for touch targets.
  - *Secondary:* Ghost style with 1px Slate-200 border and Blue-600 text.
- **User Cards:** High-density layouts featuring a 40px avatar, primary title (User Name), and metadata (Role/Status) in `label-sm`.
- **Status Badges:** Small, pill-shaped indicators with low-opacity backgrounds (e.g., Success is Green-100 bg with Green-700 text).
- **Input Fields:** Inset labels with 1px Slate-200 borders. Focus state uses a 2px Blue-500 ring.
- **Search Bar:** Fixed to the top of list views with a subtle glassmorphism effect (backdrop-blur) to maintain context while scrolling.
- **Action Sheets:** Use for destructive actions (Delete User, Revoke Access) with clear red secondary text and high-contrast "Cancel" buttons.