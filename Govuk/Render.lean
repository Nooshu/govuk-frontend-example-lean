/-
  Renderer registry and Render entrypoint for all components.

  Tracks GOV.UK Frontend Nunjucks macros / template.njk for fixture HTML parity.
  Port of govuk_components/rendering/render.py.
-/

import Govuk.Params
import Govuk.Nunjucks
import Govuk.Components.Button
import Govuk.Components.Text
import Govuk.Components.Forms
import Govuk.Components.Chrome
import Govuk.Components.Lists

namespace Govuk.Render

open Govuk Govuk.Nunjucks
open Govuk.Components.Button
open Govuk.Components.Text
open Govuk.Components.Forms
open Govuk.Components.Chrome
open Govuk.Components.Lists

/-- Re-export for callers (mirrors Python `from .nunjucks import concat_if, heading`). -/
abbrev heading := Govuk.Nunjucks.heading
abbrev concatIf := Govuk.Nunjucks.concatIf

private def unknownComponent (component : String) : String :=
  s!"govuk: '{component}' is not a GOV.UK Frontend component"

/-- Dispatch one GOV.UK Frontend component name to its renderer. -/
def renderRaw (component : String) (params : Params) : Option String :=
  match component with
  -- Button
  | "button" => some (renderButton params)
  | "exit-this-page" => some (renderExitThisPage params)
  -- Text
  | "back-link" => some (renderBackLink params)
  | "skip-link" => some (renderSkipLink params)
  | "hint" => some (renderHint params)
  | "inset-text" => some (renderInsetText params)
  | "tag" => some (renderTag params)
  | "warning-text" => some (renderWarningText params)
  | "error-message" => some (renderErrorMessage params)
  | "details" => some (renderDetails params)
  | "label" => some (renderLabel params)
  | "panel" => some (renderPanel params)
  | "phase-banner" => some (renderPhaseBanner params)
  | "feedback" => some (renderFeedback params)
  | "fieldset" => some (renderFieldset params)
  -- Forms
  | "input" => some (renderInput params)
  | "textarea" => some (renderTextarea params)
  | "select" => some (renderSelect params)
  | "file-upload" => some (renderFileUpload params)
  | "character-count" => some (renderCharacterCount params)
  | "password-input" => some (renderPasswordInput params)
  | "checkboxes" => some (renderCheckboxes params)
  | "radios" => some (renderRadios params)
  | "date-input" => some (renderDateInput params)
  -- Chrome
  | "breadcrumbs" => some (renderBreadcrumbs params)
  | "cookie-banner" => some (renderCookieBanner params)
  | "footer" => some (renderFooter params)
  | "generic-header" => some (renderGenericHeader params)
  | "header" => some (renderHeader params)
  | "language-navigation" => some (renderLanguageNavigation params)
  | "pagination" => some (renderPagination params)
  | "service-navigation" => some (renderServiceNavigation params)
  -- Lists
  | "accordion" => some (renderAccordion params)
  | "error-summary" => some (renderErrorSummary params)
  | "notification-banner" => some (renderNotificationBanner params)
  | "summary-list" => some (renderSummaryList params)
  | "table" => some (renderTable params)
  | "tabs" => some (renderTabs params)
  | "task-list" => some (renderTaskList params)
  | _ => none

/-- Return trimmed HTML for one GOV.UK Frontend component. -/
def Render (component : String) (params : Params := Params.empty) : String :=
  match renderRaw component params with
  | some html => trim html
  | none => unknownComponent component

/-- Render for call sites where the component name is a constant. -/
def MustRender (component : String) (params : Params := Params.empty) : String :=
  Render component params

/-- Return the names this package can render, sorted. -/
def Components : Array String :=
  #[
    "accordion",
    "back-link",
    "breadcrumbs",
    "button",
    "character-count",
    "checkboxes",
    "cookie-banner",
    "date-input",
    "details",
    "error-message",
    "error-summary",
    "exit-this-page",
    "feedback",
    "fieldset",
    "file-upload",
    "footer",
    "generic-header",
    "header",
    "hint",
    "input",
    "inset-text",
    "label",
    "language-navigation",
    "notification-banner",
    "pagination",
    "panel",
    "password-input",
    "phase-banner",
    "radios",
    "select",
    "service-navigation",
    "skip-link",
    "summary-list",
    "table",
    "tabs",
    "tag",
    "task-list",
    "textarea",
    "warning-text"
  ]

-- Snake_case aliases matching Python style.
abbrev render := Render
abbrev mustRender := MustRender
abbrev components := Components

end Govuk.Render
