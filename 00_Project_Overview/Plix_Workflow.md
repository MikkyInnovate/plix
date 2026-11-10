# PLIX — AI-ASSISTED PRODUCT DEVELOPMENT WORKFLOW

> Source of truth for how Plix is built. This is Mikky's document, saved verbatim on 2026-11-02. Status and tooling live in `Project_Roadmap.md`; decisions live in `Decision_Log.md`.

**Objective:** Build, design, develop, and launch a high-quality mobile-first product through a structured, multi-agent workflow.

**Core principle:** Every phase produces documented outputs that become the input for the next phase. No agent should work without understanding the product, its users, and the decisions already made.

---

## PHASE 01 — IDEA EXPLORATION & PRODUCT THINKING

**Lead:** Product Strategist (ChatGPT + Human)

This is where everything starts. Before creating a PRD, we need to understand the idea deeply.

I will share:
- The original product idea.
- The problem I want to solve.
- My vision for the product.
- Features I want to introduce.
- Existing products and competitors.
- Ideas, observations, and possible opportunities.

### Our responsibilities

We will work together to:
1. Understand the problem and the people experiencing it.
2. Challenge assumptions and identify weaknesses in the idea.
3. Evaluate the market opportunity.
4. Research competitors and identify gaps.
5. Separate essential features from unnecessary ones.
6. Explore innovative features that could differentiate the product.
7. Define the product's unique value proposition.
8. Determine what belongs in the MVP and what should come later.
9. Evaluate the business model and growth opportunities.

**Important:** Don't automatically agree with every idea. Challenge weak assumptions, identify unnecessary complexity, and suggest better alternatives.

### Deliverable

A comprehensive Product Idea & Strategy Document containing:
- Product overview.
- Problem statement.
- Target audience and user personas.
- Market opportunity.
- Competitor analysis.
- Core value proposition.
- Product pillars.
- Feature breakdown.
- MVP scope.
- Future roadmap.
- Business and growth opportunities.
- Open questions and unresolved decisions.

**Approval gate:** We must agree on the product direction before proceeding.

---

## PHASE 02 — PRD GENERATION & PRODUCT SPECIFICATION

**Lead:** PRD Writer Agent

Once the idea and strategy document are approved, hand it over to a dedicated PRD-writing agent.

The agent's responsibility is to transform our product thinking into a detailed, developer-ready Product Requirements Document.

### PRD contents

1. Product overview and objectives.
2. Problem statement.
3. Target users.
4. User needs and pain points.
5. Functional requirements.
6. Non-functional requirements.
7. Feature specifications.
8. User stories.
9. User journeys and flows.
10. Navigation structure.
11. Information architecture.
12. Screen inventory.
13. Empty, loading, error, and success states.
14. Permissions and user roles.
15. Data requirements.
16. Integrations and dependencies.
17. Acceptance criteria.
18. MVP scope and exclusions.
19. Future improvements.

### Additional instruction

The PRD agent must:
- Identify missing information rather than inventing requirements.
- Flag conflicting features.
- Avoid unnecessary complexity.
- Prioritize features based on user value and development effort.
- Make every feature testable.
- Clearly distinguish MVP requirements from future features.

### Deliverable

`01_Product_Requirements_Document.md`

The document becomes the single product reference for all subsequent agents.

**Approval gate:** Review the PRD, correct inconsistencies, and freeze the MVP scope.

---

## PHASE 03 — BRAND RESEARCH & IDENTITY DEVELOPMENT

**Lead:** Brand Research Agent + Brand Designer

With the product direction established, we move into the visual identity.

### Step 1: Brand research

Research:
- Relevant brands in the product category.
- Competitor identities.
- Visual positioning opportunities.
- Brand personality.
- Typography directions.
- Logo concepts.
- Colour psychology and accessibility.
- Visual language and design trends.

The objective isn't to imitate competitors. It's to understand the visual landscape and establish a distinctive identity.

### Step 2: Logo exploration

Explore multiple directions:
- Wordmark.
- Symbol-based logo.
- Lettermark.
- Abstract logo concepts.
- App icon possibilities.

Evaluate each direction based on recognition, simplicity, scalability, uniqueness, and suitability for a mobile application.

### Step 3: Visual identity

Develop:
- Primary and secondary colours.
- Typography system.
- Logo variations.
- Iconography direction.
- Illustration style.
- Photography direction.
- Graphic elements.
- Brand patterns.
- Motion principles.
- Brand applications.

### Step 4: Brand guidelines

Document everything in a proper brand guideline.

### Deliverables

- Logo research document.
- Logo concepts and final selection.
- Colour palette.
- Typography system.
- Brand assets.
- Brand guideline.
- Visual identity source files.

**Approval gate:** The brand identity must be approved before mobile UI production begins.

---

## PHASE 04 — MOBILE APP UI RESEARCH & REFERENCE INTELLIGENCE

**Lead:** UI Research Agent + Reference Categorization Agent

This is one of the most important stages.

Rather than designing screens from scratch or relying on random inspiration, we build a structured library of high-quality mobile UI references.

### Step 1: Collect 200 mobile UI references

Collect approximately 200 screenshots from excellent mobile applications.

Sources may include:
- Mobbin.
- Page Flows.
- Screenlane.
- Behance.
- Dribbble.
- Real applications and app stores.
- Other relevant product design galleries.

Focus on actual product experiences, not just attractive Dribbble concepts.

### Step 2: Categorize the references

The Reference Categorization Agent receives the screenshots and sorts them into categories.

For example:

| Category | Screens to collect |
|---|---|
| Onboarding | Welcome, registration, account setup |
| Authentication | Login, signup, password recovery |
| Home | Dashboard, feeds, discovery |
| Navigation | Tab bars, menus, navigation patterns |
| Search | Search, filters, results |
| Library | Collections, saved items, folders |
| Content | Document previews, readers, details |
| Upload | File selection, scanning, upload progress |
| Profile | User profile, settings, preferences |
| Community | Sharing, contributions, engagement |
| Feedback | Empty states, errors, success states |

### Step 3: Reference evaluation

A separate UI Research Agent evaluates the references.

It should assess:
- Layout and hierarchy.
- Navigation patterns.
- Information density.
- Typography.
- Spacing.
- Interaction patterns.
- Accessibility.
- Visual consistency.
- Suitability for our product.

### Step 4: Match references to our product

The agent must compare the categorized references against:
- The approved PRD.
- Our user journeys.
- Our feature requirements.
- Our brand identity.
- Our mobile design principles.

It then selects the most relevant references for each screen.

**Important:** We aren't trying to use all 200 references. We are building a research library from which the best patterns are selected.

### Deliverables

- 200-reference screenshot library.
- Categorized reference folders.
- Reference analysis document.
- Selected UI references per screen.
- UI inspiration and interaction guidelines.

**Approval gate:** Review the selected references and approve the direction before implementation.

---

## PHASE 05 — MOBILE DESIGN SYSTEM & APP ARCHITECTURE

**Lead:** Product Designer + Design System Agent

Now we combine the brand identity, PRD, and UI research.

### Step 1: Establish mobile design foundations

Define:
- Colour tokens.
- Typography scale.
- Spacing system.
- Grid and layout rules.
- Border radii.
- Elevation and shadows.
- Icon system.
- Component states.
- Responsive behaviour.
- Accessibility rules.

### Step 2: Build reusable components

Create a component library covering:
- Buttons.
- Inputs.
- Navigation bars.
- Bottom sheets.
- Cards.
- Lists.
- Tabs.
- Modals.
- Search components.
- Upload components.
- Document previews.
- Empty states.
- Loading states.
- Feedback components.

Every component must have consistent variants and interaction states.

### Step 3: Establish app architecture

Translate the PRD into:
- Screen inventory.
- Navigation architecture.
- Screen-to-screen relationships.
- Feature groupings.
- Shared component requirements.
- Data and integration dependencies.

### Deliverables

- Mobile design system.
- Component library.
- Design tokens.
- App architecture.
- Navigation map.
- Screen inventory.

**Approval gate:** The foundations must be consistent before designing individual screens.

---

## PHASE 05b — CUSTOM ILLUSTRATION FOR THE APP *(added 2026-11-04 by Mikky)*

> Mikky: "add to the workflow… the phase we do custom illustration for the app."

After the squirrel character is picked, and alongside the design system, we make the app's own illustrations: onboarding and Tag creation, empty states, the four celebration tiers, offline and error states, permission asks, earned icons and store screenshots. Every piece follows the brand (Orchid, the logo B sticker geometry, the squirrel as the only orange) and is delivered as SVG and Lottie, ready for Flutter, before Phase 06 screens are final. The full deliverables are in `Agent_Deliverables.md` → Phase 05b.

## PHASE 06 — MOBILE APP UI PRODUCTION

**Lead:** UI Design Agent + Human Product Designer

This is where we start building the actual application interface.

### Step 1: Build screen by screen

For every screen:

1. Read the relevant PRD requirements.
2. Review the approved reference screenshots.
3. Identify the interaction and information hierarchy.
4. Apply the brand identity.
5. Use the established design system.
6. Build the screen.
7. Check consistency with related screens.
8. Validate all relevant states.

**Review rule (Mikky, 2026-11-05): never show a broken mockup.** What Mikky reviews is clean, finished design frames: nothing clipped, cut off, overlapping or half-working. Interactivity isn't needed at a design review; it belongs to Step 3 (prototype). Before any review, the builder, then the inspector, then the PM screenshot every frame Mikky will see and check each one by eye for cut text, elements sliced by the frame edge, overflow, and content under the Scan button or nav bar. Horizontal scrollers start on the 16 dp gutter and show an intentional peek. Lint and automated checks don't replace this look. Any broken frame goes back to the builder before Mikky sees it.

### Step 2: Design complete experiences

Don't design isolated screens.

Design complete user journeys, including:
- First-time user experience.
- Returning user experience.
- Primary feature interactions.
- Navigation between features.
- Error and recovery experiences.
- Empty and populated states.

### Step 3: Prototype and validate

Connect screens into realistic flows.

Review:
- Navigation logic.
- Interaction consistency.
- Ease of use.
- Visual hierarchy.
- Accessibility.
- Usability on different mobile screen sizes.

### Deliverables

- Complete mobile application UI.
- Interactive prototypes.
- Reusable components.
- Screen states.
- Updated design system.

**Approval gate:** The complete core user journeys must work before development is considered complete.

---

## PHASE 07 — DEVELOPMENT, CONTINUOUS REVIEW & QUALITY CONTROL

**Lead:** Development Agent + Independent UI Reviewer + Human Supervisor

Development should happen alongside continuous design review, not as one large task followed by a review at the end.

### Step 1: Development setup

The developer agent receives:
- Approved PRD.
- Brand guidelines.
- Design system.
- UI references.
- Approved screen designs.
- App architecture.
- Technical requirements.

It then establishes:
- Project structure.
- Development environment.
- Component architecture.
- Navigation.
- Backend and database connections.
- Authentication.
- API integrations.
- Error handling.

### Step 2: Build in small increments

Develop the application feature by feature.

For each feature:

1. Developer implements the feature.
2. Reviewer checks it against the approved design.
3. Reviewer checks functionality against the PRD.
4. Reviewer identifies inconsistencies and bugs.
5. Developer receives the feedback.
6. Developer fixes the issues immediately.
7. Reviewer verifies the corrections.
8. Feature is marked complete.

### Step 3: Independent review

The reviewer must not simply approve whatever the developer produces.

It should inspect:

**Visual quality**
- Layout accuracy.
- Typography.
- Spacing.
- Colours.
- Component consistency.
- Responsive behaviour.

**Functional quality**
- Buttons and interactions.
- Navigation.
- Forms and validation.
- Uploads and downloads.
- Database operations.
- Authentication.
- Error handling.

**Product quality**
- Does the implementation match the PRD?
- Does the experience make sense?
- Are there unnecessary steps?
- Are important user states missing?
- Can users complete their primary tasks?

### Step 4: Testing

Run:
- Functional testing.
- Visual regression checks.
- Cross-device testing.
- Performance testing.
- Accessibility checks.
- Security checks.
- Real-user journey testing.

### Important rule

Never allow the developer agent to review and approve its own work as the only quality check.

### Deliverables

- Working mobile application.
- Completed feature checklist.
- Bug and issue tracker.
- QA report.
- Verified user journeys.

**Approval gate:** No critical bugs, broken core flows, or unresolved major design inconsistencies.

---

## PHASE 08 — FIGMA HANDOFF, FINAL REVIEW & LAUNCH

**Lead:** Design Lead + Development Lead + QA Agent

Once the application is complete:

### Step 1: Finalize Figma

Ensure the final design is organized into:
- Cover and project overview.
- Brand identity.
- Design foundations.
- Components.
- Complete application screens.
- Prototypes.
- Interaction states.
- Developer specifications.

The Figma file must represent the final approved implementation, not an outdated version of the design.

If development happens in code first, synchronize or recreate the final approved screens in editable Figma components.

### Step 2: Final product audit

Review:
- Product requirements.
- Visual quality.
- Functionality.
- Performance.
- Mobile responsiveness.
- Accessibility.
- Security.
- User experience.

### Step 3: Launch preparation

Prepare:
- App store assets, if applicable.
- Product screenshots.
- Landing page.
- Product description.
- Onboarding experience.
- Analytics and event tracking.
- Feedback collection.
- Launch communication.
- User support and bug reporting.

### Step 4: Post-launch improvement

Monitor:
- Activation.
- User retention.
- Feature adoption.
- User feedback.
- Drop-off points.
- Performance.
- Conversion.

Use real user behaviour to prioritize the next improvements.

### Final deliverables

- Production-ready mobile application.
- Organized Figma file.
- Final design system.
- Technical documentation.
- QA report.
- Launch assets.
- Post-launch improvement roadmap.

---

# AGENT STRUCTURE

Each agent should have one clear responsibility.

| Agent | Responsibility |
|---|---|
| Product Strategist | Idea evaluation, research and product direction |
| PRD Writer | Convert approved strategy into detailed requirements |
| Brand Research Agent | Brand research and visual positioning |
| Brand Designer | Logo and visual identity |
| UI Research Agent | Collect and analyze mobile UI references |
| Reference Categorization Agent | Sort and organize screenshots |
| Design System Agent | Build tokens and reusable components |
| UI Design Agent | Produce the mobile application interface |
| Development Agent | Implement the application |
| Independent Reviewer | Review implementation and identify issues |
| QA Agent | Test the complete application |
| Launch Agent | Prepare launch and growth materials |

One agent can perform more than one role when necessary, but responsibilities and approval authority should remain clear.

---

# SPEED & EXECUTION PRINCIPLES

We have limited time, so the process must be efficient.

**1. Documentation is mandatory.** Every phase must produce a document, file, or approved artifact.

**2. One source of truth.** Agents must always work from the latest approved PRD, brand document, design system, and implementation specifications.

**3. Avoid unnecessary research.** Research should answer a specific product or design question. Don't spend days collecting inspiration without making decisions.

**4. Work in parallel where possible.** Brand research, competitor research, and technical feasibility research can overlap once the product direction is established.

**5. Build the MVP first.** Prioritize the core experience. Advanced features should not delay the first release.

**6. Review continuously.** Catching a design or functionality issue immediately is cheaper than fixing it after the entire application is built.

**7. Use approval checkpoints.** Agents shouldn't move forward with unresolved major decisions.

**8. Maintain a decision log.** Document important decisions, why they were made, and what they affect.

**9. Don't confuse completion with quality.** A screen is not complete simply because it has been generated. It must meet the product, design, and functional requirements.

**10. Keep a launch mindset.** Every task should contribute to a better product or a faster, safer launch.

---

# PROJECT DOCUMENTATION STRUCTURE

Maintain one central project folder:

```text
PLIX/
│
├── 00_Project_Overview/
│   ├── Product_Vision.md
│   ├── Project_Roadmap.md
│   └── Decision_Log.md
│
├── 01_Product_Strategy/
│   ├── Idea_Exploration.md
│   ├── Market_Research.md
│   ├── Competitor_Analysis.md
│   └── Product_Strategy.md
│
├── 02_PRD/
│   ├── Product_Requirements.md
│   ├── User_Flows.md
│   ├── Feature_Specifications.md
│   └── Acceptance_Criteria.md
│
├── 03_Brand_Identity/
│   ├── Brand_Research.md
│   ├── Logo/
│   ├── Colour_System.md
│   ├── Typography.md
│   └── Brand_Guidelines.md
│
├── 04_UI_Research/
│   ├── References/
│   ├── Categorized_References/
│   ├── Reference_Analysis.md
│   └── Selected_References.md
│
├── 05_Design_System/
│   ├── Design_Tokens.md
│   ├── Components.md
│   └── Design_Guidelines.md
│
├── 06_Mobile_App/
│   ├── Screen_Inventory.md
│   ├── User_Flows.md
│   ├── UI_Screens/
│   └── Prototypes/
│
├── 07_Development/
│   ├── Technical_Documentation.md
│   ├── Development_Progress.md
│   └── Integration_Documentation.md
│
├── 08_QA/
│   ├── Test_Cases.md
│   ├── Bug_Tracker.md
│   └── QA_Report.md
│
└── 09_Launch/
    ├── Launch_Checklist.md
    ├── Marketing_Assets/
    └── Post_Launch_Roadmap.md
```

---

# DEFINITION OF DONE

We are only ready to launch when:

- [ ] The product solves the agreed problem.
- [ ] The MVP matches the approved PRD.
- [ ] The brand identity is consistent.
- [ ] The mobile UI follows the design system.
- [ ] Core user journeys work from beginning to end.
- [ ] All critical interactions work.
- [ ] The independent reviewer has approved the implementation.
- [ ] QA has verified the application.
- [ ] No critical bugs remain.
- [ ] Final designs are documented in Figma.
- [ ] Launch assets and analytics are ready.

**The ultimate goal:** Build a product that feels intentional, polished, easy to use, and genuinely useful — not just an application that looks good in screenshots.
