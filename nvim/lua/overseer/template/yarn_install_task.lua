return {
  name = '(Overseer) yarn install',
  builder = function()
    return {
      cmd = { 'yarn', 'install' },
      components = {
        { 'on_complete_notify' },
        { 'on_complete_dispose', timeout = 1, statuses = { 'SUCCESS' } },
        'default',
      },
    }
  end,
  condition = {
    dir = { '~/p/', '~/.treehouse/' },
  },
}
