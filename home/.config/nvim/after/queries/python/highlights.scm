;; extends
; The name of a type where it is defined (lua/monokai_ph.lua). Priority 130 is over a language server (125 to 127),
; which gives a definition and a use the same word.
((class_definition name: (identifier) @ph.name) (#set! priority 130))
((type_alias_statement . (type (identifier) @ph.name)) (#set! priority 130))
((type_alias_statement . (type (generic_type (identifier) @ph.name))) (#set! priority 130))
