"""Exercise the packaged HTML in Chromium without external resources."""
from os import getenv
from pathlib import Path
from zipfile import ZipFile
from playwright.sync_api import sync_playwright


def inspect(page):
    page.wait_for_selector('#load', state='hidden')
    assert page.locator('#name').inner_text() == 'Full assembly'
    page.click('#gallery')
    assert page.locator('#photos').is_visible()
    assert page.evaluate("Array.from(document.querySelectorAll('#photos img')).every(i=>i.naturalWidth>1000)")
    page.click('#back3d')
    page.click('#studioPhoto')
    assert page.locator('#full .hero').count() == 4
    assert page.locator('#photos img').count() == 11
    page.click('#back3d')
    for part in ['usb','data','hdmi','lan','fan','switches','rtc','mcu','cpu','nvme','wifi','gpio']:
        page.select_option('#inspect',part)
        assert page.locator('#viewer[data-close]').count() == 1
        assert page.locator('#name').inner_text() == ('Full assembly' if part in ['usb','data','hdmi','lan','fan','switches'] else 'Bare board')
    page.click('#models button:first-child')
    assert not page.locator('#inspect').input_value()
    page.click('#measure')
    page.wait_for_selector('#dims text')
    assert set(page.locator('#dims text').all_text_contents()) == {'120 mm','102 mm','49.45 mm'}
    with page.expect_download() as capture:
        page.click('#snap')
    assert capture.value.path().read_bytes()[:8] == b'\x89PNG\r\n\x1a\n'
    page.click('#models button:nth-child(3)')
    page.wait_for_function("document.querySelector('#dims').textContent.includes('114.82')")
    assert set(page.locator('#dims text').all_text_contents()) == {'114.82 mm','101.02 mm','42.6 mm'}
    assert not page.locator('#slider').is_visible()
    page.set_viewport_size({'width':390,'height':844})
    for index in [2,3,4,5,6,7,1]:
        which = '#views button:nth-child('+str(index)+')'
        page.click(which)
        page.wait_for_selector(which+'[aria-pressed=true]')
    page.click('#models button:nth-child(2)')
    page.locator('#spread').fill('75')
    assert page.locator('#percent').inner_text() == '75%'
    assert not page.locator('#dims text').count()
    page.click('#models button:first-child')
    page.locator('#spread').fill('100')
    assert page.locator('#percent').inner_text() == '100%'
    page.click('#reset')
    assert page.locator('#spread').input_value() == '0'
    page.click('#theme')
    assert page.locator('body').get_attribute('class') == 'dark'
    page.click('#spin')
    page.wait_for_function("!document.querySelector('#views [aria-pressed=true]')")
    page.click('#spin')
    page.click('#plus')
    page.click('#minus')
    page.click('#reset')
    page.mouse.move(152,360)
    page.mouse.down()
    page.mouse.move(201,408)
    page.mouse.up()
    page.wait_for_function("!document.querySelector('#views [aria-pressed=true]')")
    assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')


if __name__ == '__main__':
    with ZipFile('Quantz-C1-Studio.zip') as archive:
        html = Path('Quantz-C1-Studio.html').read_bytes()
        assert archive.read('Quantz-C1-Studio.html') == html
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=getenv('CHROMIUM'),headless=True,
            args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
        page = browser.new_page(viewport={'width':1080,'height':740},device_scale_factor=.32)
        page.set_default_timeout(180000)
        errors, requests = [], []
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.on('console', lambda msg: errors.append(msg.text[:512]) if msg.type=='error' else None)
        page.on('request',lambda r:requests.append(r.url))
        page.route('http://studio.test/',lambda route:route.fulfill(body=html,content_type='text/html'))
        page.goto('http://studio.test/')
        inspect(page)
        assert not errors, errors
        assert requests == ['http://studio.test/'], requests
        page.close()
        phone = browser.new_page(viewport={'width':360,'height':720},has_touch=True,is_mobile=True)
        phone.add_init_script('window.WebGL2RenderingContext=undefined')
        phone.route('http://studio.test/',lambda route:route.fulfill(body=html,content_type='text/html'))
        phone.goto('http://studio.test/',timeout=90000)
        assert phone.locator('#photos').is_visible()
        assert phone.locator('#viewer').is_hidden()
        phone.locator('a[href="#bare"]').tap()
        phone.locator('#bare .hero').first.tap()
        assert phone.locator('#bare .expanded').count() == 1
        browser.close()
        print('Offline archive, all modes, dimensions, PNG, seven angles and controls passed.')
