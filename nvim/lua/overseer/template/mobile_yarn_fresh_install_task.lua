return {
  name = '(Overseer) Mobile: yarn fresh install',
  builder = function()
    return {
      cmd = { 'bash', '-c', 'rm -rf node_modules && yarn cache clean && yarn install' },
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
