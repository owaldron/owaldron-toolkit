return {
  {
    "vito-c/nvim-icat",
    cmd = { "IcatShow", "IcatShowPop", "IcatTty" },
    config = function()
      require("nvim-icat").setup()
    end,
  },
}
