const assert = require('node:assert/strict');
const {chromium} = require(process.argv[2]);
const url = process.argv[3];
const name = process.argv[4];
(async () => {
  const browser = await chromium.launch({headless:true,args:['--enable-unsafe-swiftshader']});
  try {
    const page = await browser.newPage({viewport:{width:1280,height:840}});
    const failures = [];
    const badStatus = [];
    const wasm = [];
    page.on('pageerror',error=>failures.push(String(error)));
    page.on('response',res=>{
      const optionalEffectConfig = name==='Anemoia Effect' && res.status()===404 && new URL(res.url()).pathname.endsWith('/effectcraft-config.json');
      if (!optionalEffectConfig && res.url().startsWith(url.replace(/\/$/,'')+'/') && res.status()>=400) badStatus.push(res.url()+' '+res.status());
      if (res.ok() && /\.wasm$|\.part-[a-z]+$/.test(new URL(res.url()).pathname)) wasm.push(res.url());
    });
    await page.goto(url, {waitUntil:'load', timeout:90000});
    assert.ok((await page.title()).includes(name), 'Wrong page title');
    await page.waitForFunction(()=>document.querySelector('canvas')?.width>100,{},{timeout:120000});
    if (name==='Anemoia Photo') {
      await page.locator('#photocraft_loading').waitFor({state:'hidden',timeout:120000});
      assert.equal(await page.locator('#photocraft_stopped').isVisible(),false);
    }
    await page.waitForTimeout(2000);
    assert.ok(wasm.length>0,'No delivered wasm payload observed');
    assert.deepEqual(badStatus,[]);
    assert.deepEqual(failures,[]);
    await page.screenshot({path:process.env.RUNNER_TEMP+'/anemoia-browser.png'});
    console.log('Verified packaged page title, canvas and WebAssembly load. Not a format round trip.');
  } finally { await browser.close(); }
})().catch(e=>{console.error(e);process.exit(1)});
