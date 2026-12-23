;; extends
; The name of a type where it is defined (lua/monokai_ph.lua). Priority 130 is over a language server (125 to 127),
; which gives a definition and a use the same word.
; with a body only: "struct Point p;" is a use
((struct_specifier name: (type_identifier) @ph.name body: (_)) (#set! priority 130))
((union_specifier name: (type_identifier) @ph.name body: (_)) (#set! priority 130))
((enum_specifier name: (type_identifier) @ph.name body: (_)) (#set! priority 130))
((type_definition declarator: (type_identifier) @ph.name) (#set! priority 130))
