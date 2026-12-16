---@meta _

---@class Child
---@field flush fun(self: Child): boolean, Error?

---@class File
---@field path Path

---@class fs__File
---@field path Path

---@class Permit
---@field drop fun(self: Permit)

---@class rt__Args
---@field chooser_file Path?

---@class th
---@field indicator { padding: { open: string, close: string } }

---@class ya
---@field exec fun(action: string, args: table<integer|string, Sendable>): Sendable
---@field percent_decode fun(str: string): string
---@field percent_encode fun(str: string): string
---@field readable_size fun(size: integer): string

---@class YaziHeader
---@field LEFT 0
---@field RIGHT 1
---@field children_add fun(self: YaziHeader, fn: string|(fun(header: YaziHeader): AsLine), order: integer, side?: 0|1): integer
Header = {}

---@class YaziLinemode
---@field _file fs__File
Linemode = {}
