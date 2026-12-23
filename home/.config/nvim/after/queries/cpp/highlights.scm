;; extends
; The name of a type where it is defined (lua/monokai_ph.lua). Priority 130 is over a language server (125 to 127),
; which gives a definition and a use the same word.
((class_specifier name: (type_identifier) @ph.name body: (_)) (#set! priority 130))
((alias_declaration name: (type_identifier) @ph.name) (#set! priority 130))
