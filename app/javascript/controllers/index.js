// Import and register all your controllers from the importmap via controllers/**/*_controller
import { application } from "controllers/application"
import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading"
eagerLoadControllersFrom("controllers", application)

// Controllers prontos do stimulus-components (https://www.stimulus-components.com).
import Dialog from "@stimulus-components/dialog"
import Notification from "@stimulus-components/notification"
import TextareaAutogrow from "stimulus-textarea-autogrow"

application.register("dialog", Dialog)
application.register("notification", Notification)
application.register("textarea-autogrow", TextareaAutogrow)
