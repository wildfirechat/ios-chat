//
//  ContactListViewController.m
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/7.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import "WFCUContactListViewController.h"
#import <WFChatClient/WFCChatClient.h>
#import <SDWebImage/SDWebImage.h>
#import "WFCUProfileTableViewController.h"
#import "WFCUContactSelectTableViewCell.h"
#import "WFCUContactTableViewCell.h"
#import "pinyin.h"
#import "WFCUFavGroupTableViewController.h"
#import "WFCUFriendRequestViewController.h"
#import "UITabBar+badge.h"
#import "WFCUNewFriendTableViewCell.h"
#import "WFCUAddFriendViewController.h"
#import "MBProgressHUD.h"
#import "WFCUFavChannelTableViewController.h"
#import "WFCUConfigManager.h"
#import "UIView+Toast.h"
#import "UIImage+ERCategory.h"
#import "UIFont+YH.h"
#import "UIColor+YH.h"
#import "WFCUPinyinUtility.h"
#import "WFCUImage.h"
#import "WFCUOrganizationCache.h"
#import "WFCUOrganization.h"
#import "WFCUOrganizationViewController.h"
#import "WFCUOrgRelationship.h"
#import "WFCUDomainTableViewController.h"
#import "WFCUPadUtility.h"
#import "WFCUPadSearchResultViewController.h"

@interface WFCUContactListViewController () <UITableViewDataSource, UISearchControllerDelegate, UITableViewDelegate, UITableViewDataSource, UISearchResultsUpdating, WFCUPadSearchResultDelegate>
@property (nonatomic, strong)UITableView *tableView;
@property (nonatomic, strong)NSMutableArray<WFCCUserInfo *> *dataArray;
@property (nonatomic, strong)NSMutableArray<NSString *> *selectedContacts;

@property (nonatomic, strong) NSMutableArray<WFCCUserInfo *> *searchList;
@property (nonatomic, strong)  UISearchController       *searchController;

@property(nonatomic, strong) NSMutableDictionary *resultDic;

@property(nonatomic, strong) NSDictionary *allFriendSectionDic;
@property(nonatomic, strong) NSArray *allKeys;

@property(nonatomic, assign)BOOL sorting;
@property(nonatomic, assign)BOOL needSort;
@property(nonatomic, strong)UIActivityIndicatorView *activityIndicator;

@property(nonatomic, assign)BOOL meshEnabled;

//iPad 双栏下承载搜索结果的右栏页面。非 nil 即表示「搜索结果在右栏」这一形态生效中，
//此时左栏那张表始终是完整通讯录，不再被搜索结果顶掉。
@property(nonatomic, strong) WFCUPadSearchResultViewController *padSearchVC;
//右栏那张表自己的分组数据。左栏那份（allFriendSectionDic / allKeys）留给完整通讯录，
//两份各排各的 —— 单栏下搜索是「把列表换成结果」，双栏下是「另开一页」，不能共用一份。
@property(nonatomic, strong) NSDictionary *padSearchSectionDic;
@property(nonatomic, strong) NSArray *padSearchKeys;
@end

static NSMutableDictionary *hanziStringDict = nil;
static NSString *wfcstar = @"☆";
static NSString *aiRobot = @"AI";
@implementation WFCUContactListViewController

- (instancetype)init {
    self = [super init];
    if (self) {
        [self setup];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)aDecoder {
    self = [super initWithCoder:aDecoder];
    if (self) {
        [self setup];
    }
    return self;
}

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        [self setup];
    }
    return self;
}

- (void)setup {
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onFriendRequestUpdated:) name:kFriendRequestUpdated object:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // Do any additional setup after loading the view.
    CGRect frame = self.view.frame;
    self.tableView = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, frame.size.height)];
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    if (@available(iOS 15, *)) {
        self.tableView.sectionHeaderTopPadding = 0;
    }
    self.tableView.backgroundColor = [WFCUConfigManager globalManager].backgroudColor;
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleHeight | UIViewAutoresizingFlexibleWidth;
    self.tableView.tableHeaderView = nil;
    self.meshEnabled = [[WFCCIMService sharedWFCIMService] isMeshEnabled];
    if (self.selectContact) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:WFCString(@"Cancel") style:UIBarButtonItemStyleDone target:self action:@selector(onLeftBarBtn:)];
        
        if(self.multiSelect) {
            self.selectedContacts = [[NSMutableArray alloc] init];
            [self updateRightBarBtn];
        }
    } else {
      self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[WFCUImage imageNamed:@"nav_add_friend"] style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
    }
    self.view.backgroundColor = [WFCUConfigManager globalManager].backgroudColor;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onUserInfoUpdated:) name:kUserInfoUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onContactsUpdated:) name:kFriendListUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onClearAllUnread:) name:@"kTabBarClearBadgeNotification" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onRootOrganizationUpdated:) name:kRootOrganizationUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onMyOrganizationUpdated:) name:kMyOrganizationUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onOrganizationUpdated:) name:kOrganizationUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onOrgRobotsUpdated:) name:kOrgRobotsUpdated object:nil];
    
    _searchList = [NSMutableArray array];
    
    self.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
    self.searchController.searchResultsUpdater = self;
    self.searchController.delegate = self;
    self.searchController.dimsBackgroundDuringPresentation = NO;
    
    if (self.selectContact) {
        //选人形态（用户文件选好友、转发、拉群等）在 iPad 右栏/模态里，导航栏很宽，
        //自定义白色背景图（固定宽度/高度）会渲染不对（白边漏出/蓝晕/胶囊形，同「我的文件」问题），
        //改用系统默认外观，任何栏宽下都渲染正确。
        self.searchController.searchBar.searchBarStyle = UISearchBarStyleDefault;
    } else {
        //通讯录 tab（左栏 320/360pt）：保持原有自定义白色背景，与适配前逐字节一致
        if (@available(iOS 13, *)) {
            self.searchController.searchBar.searchBarStyle = UISearchBarStyleDefault;
            self.searchController.searchBar.searchTextField.backgroundColor = [WFCUConfigManager globalManager].naviBackgroudColor;
            UIImage* searchBarBg = [UIImage imageWithColor:[UIColor whiteColor] size:CGSizeMake(self.view.frame.size.width - 8 * 2, 36) cornerRadius:4];
            [self.searchController.searchBar setSearchFieldBackgroundImage:searchBarBg forState:UIControlStateNormal];
        } else {
            [self.searchController.searchBar setValue:WFCString(@"Cancel") forKey:@"_cancelButtonText"];
        }
    }
    
    if (@available(iOS 9.1, *)) {
        self.searchController.obscuresBackgroundDuringPresentation = NO;
    }
    
    [self.searchController.searchBar setPlaceholder:WFCString(@"SearchContact")];

    if (@available(iOS 11.0, *)) {
        self.navigationItem.searchController = _searchController;
        _searchController.hidesNavigationBarDuringPresentation = YES;
    } else {
        self.tableView.tableHeaderView = _searchController.searchBar;
    }
    self.definesPresentationContext = YES;
    //双栏下这条搜索框只是一颗按钮：点它不取焦点，只把搜索页压进右栏，输入框长在那张页面上。
    //选人形态（转发、拉群、@某人）是模态弹出的一页，没有「左栏列表 + 右栏内容」，不装。
    if (!self.selectContact) {
        [WFCUPadUtility installSearchTriggerOnSearchBar:_searchController.searchBar
                                                 target:self
                                                 action:@selector(onPadSearchEntryTapped)];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(onPadDetailChanged:)
                                                     name:WFCUPadDetailDidChangeNotification
                                                   object:nil];
    }

    self.tableView.sectionIndexColor = [UIColor colorWithHexString:@"0x4e4e4e"];
    [self.view addSubview:self.tableView];
    
    [self.view bringSubviewToFront:self.activityIndicator];
    
    [self.tableView reloadData];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    //分栏形态会变（旋转、Stage Manager、Slide Over），同步一下顶上那条搜索框能不能取焦点
    [WFCUPadUtility syncSearchTriggerOnSearchBar:self.searchController.searchBar];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self.tableView reloadData];
        }
    }
}
    
- (void)updateRightBarBtn {
    if(self.selectedContacts.count == 0) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:WFCString(@"Ok") style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
        self.navigationItem.rightBarButtonItem.enabled = NO;
    } else {
        if (self.multiSelect && self.maxSelectCount > 1) {
            self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:[NSString stringWithFormat:@"%@(%d/%d)", WFCString(@"Ok"),  (int)self.selectedContacts.count, self.maxSelectCount] style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
        } else {
            self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:[NSString stringWithFormat:@"%@(%d)", WFCString(@"Ok"),  (int)self.selectedContacts.count] style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
        }
    }
}

- (void)onRightBarBtn:(UIBarButtonItem *)sender {
  if (self.selectContact) {
    if (self.selectedContacts) {
        [self left:^{
            self.selectResult(self.selectedContacts);
        }];
    }
  } else {
    UIViewController *addFriendVC = [[WFCUAddFriendViewController alloc] init];
    addFriendVC.hidesBottomBarWhenPushed = YES;
    [self.navigationController pushViewController:addFriendVC animated:YES];
  }
}

- (void)onLeftBarBtn:(UIBarButtonItem *)sender {
    if (self.cancelSelect) {
        self.cancelSelect();
    }
    [self left:nil];
}

- (void)left:(void (^)(void))completion {
    if (self.isPushed) {
        [self.navigationController popViewControllerAnimated:YES];
        if(completion) {
            completion();
        }
    } else {
        [self.navigationController dismissViewControllerAnimated:YES completion:completion];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    
    self.dataArray = [[NSMutableArray alloc] init];
    if (self.selectContact) {
        [self loadContact:NO];
    } else {
        [self loadContact:YES];
        [self updateBadgeNumber];
    }
}

- (void)loadContact:(BOOL)forceLoadFromRemote {
    [self.dataArray removeAllObjects];
    NSArray *userIdList;
    if (self.candidateUsers.count) {
        userIdList = self.candidateUsers;
    } else {
        userIdList = [[WFCCIMService sharedWFCIMService] getMyFriendList:forceLoadFromRemote];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:@"wfc_uikit_had_pc_session"]) {
            if (![userIdList containsObject:[WFCUConfigManager globalManager].fileTransferId]) {
                NSMutableArray *ma = [userIdList mutableCopy];
                [ma addObject:[WFCUConfigManager globalManager].fileTransferId];
                userIdList = [ma copy];
            }
        }
        if([WFCUConfigManager globalManager].aiRobotId.length && ![userIdList containsObject:[WFCUConfigManager globalManager].aiRobotId]) {
            NSMutableArray *ma = [userIdList mutableCopy];
            [ma addObject:[WFCUConfigManager globalManager].aiRobotId];
            userIdList = [ma copy];
        }
    }
    self.dataArray = [[[WFCCIMService sharedWFCIMService] getUserInfos:userIdList inGroup:self.groupId] mutableCopy];
    self.needSort = YES;
}

- (void)setNeedSort:(BOOL)needSort {
    _needSort = needSort;
    if (needSort && !self.sorting) {
        _needSort = NO;
        if (self.padSearchVC) {
            //双栏：结果排进右栏那张表，左栏保持完整通讯录
            [self sortPadSearchList];
        } else if (self.searchController.active) {
            [self sortAndRefreshWithList:self.searchList];
        } else {
            [self sortAndRefreshWithList:self.dataArray];
        }
    }
}

- (void)onUserInfoUpdated:(NSNotification *)notification {
    BOOL needRefresh = NO;
    NSArray<WFCCUserInfo *> *userInfoList = notification.userInfo[@"userInfoList"];
    for (WFCCUserInfo *userInfo in userInfoList) {
        for (WFCCUserInfo *ui in self.dataArray) {
            if ([ui.userId isEqualToString:userInfo.userId]) {
                needRefresh = YES;
                [ui cloneFrom:userInfo];
            }
        }
    }
    
    if(needRefresh) {
        self.needSort = needRefresh;
    }
}

- (void)onContactsUpdated:(NSNotification *)notification {
    [self loadContact:NO];
}

- (void)onRootOrganizationUpdated:(NSNotification *)notification {
    [self.tableView reloadData];
}

- (void)onMyOrganizationUpdated:(NSNotification *)notification {
    [self.tableView reloadData];
}

- (void)onOrganizationUpdated:(NSNotification *)notification {
    [self.tableView reloadData];
}

- (void)onOrgRobotsUpdated:(NSNotification *)notification {
    // 机器人入口/列表数据更新
    [self.tableView reloadData];
}

- (void)sortAndRefreshWithList:(NSArray *)friendList {
    self.sorting = YES;
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        self.resultDic = [WFCUContactListViewController sortedArrayWithPinYinDic:friendList];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.allFriendSectionDic = self.resultDic[@"infoDic"];
            self.allKeys = self.resultDic[@"allKeys"];
          if (!self.selectContact && !self.searchController.active) {
            UILabel *countLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.tableView.frame.size.width, 48)];
            countLabel.textAlignment = NSTextAlignmentCenter;
            
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.frame.size.width, 0.5)];
            line.backgroundColor = [UIColor colorWithRed:0.7 green:0.7 blue:0.7 alpha:0.8];
            [countLabel addSubview:line];
            
            [countLabel setText:[NSString stringWithFormat:WFCString(@"NumberOfContacts"), (int)self.dataArray.count]];
            countLabel.font = [UIFont scaledSystemFontOfSize:14];
            countLabel.textColor = [UIColor grayColor];
            
            self.tableView.tableFooterView = countLabel;
          } else {
            self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
          }
            
            [self.tableView reloadData];
            self.sorting = NO;
            if (self.needSort) {
                self.needSort = self.needSort;
            }
            [self.activityIndicator stopAnimating];
            self.activityIndicator.hidden = YES;
        });
    });
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

- (void)onFriendRequestUpdated:(id)sender {
    [self updateBadgeNumber];
}

- (void)onClearAllUnread:(NSNotification *)notification {
    if ([notification.object intValue] == 1) {
        [[WFCCIMService sharedWFCIMService] clearUnreadFriendRequestStatus];
        [self updateBadgeNumber];
    }
}

- (void)updateBadgeNumber {
    int count = [[WFCCIMService sharedWFCIMService] getUnreadFriendRequestStatus];
    [self.tabBarController.tabBar showBadgeOnItemIndex:1 badgeValue:count];
}


#pragma mark - 双栏：左栏通讯录 / 右栏搜索结果

//这张表是不是搜索结果表。双栏形态下左右两张表共用同一套 dataSource，靠 tableView 参数分辨；
//单栏（含 iPhone）下 padSearchVC 恒为 nil，取值与改之前逐字节一致。
- (BOOL)isSearchTableView:(UITableView *)tableView {
    if (self.padSearchVC) {
        return tableView == self.padSearchVC.tableView;
    }
    return self.searchController.active;
}

- (NSArray *)keysForTableView:(UITableView *)tableView {
    if (self.padSearchVC && tableView == self.padSearchVC.tableView) {
        return self.padSearchKeys;
    }
    return self.allKeys;
}

- (NSDictionary *)sectionDicForTableView:(UITableView *)tableView {
    if (self.padSearchVC && tableView == self.padSearchVC.tableView) {
        return self.padSearchSectionDic;
    }
    return self.allFriendSectionDic;
}

//只把搜索结果排进右栏那张表，左栏那份完整通讯录原封不动 ——
//否则每敲一个字都要把整本通讯录重排一遍。
- (void)sortPadSearchList {
    self.sorting = YES;
    NSArray *list = [self.searchList copy];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSDictionary *result = [WFCUContactListViewController sortedArrayWithPinYinDic:list];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.padSearchSectionDic = result[@"infoDic"];
            self.padSearchKeys = result[@"allKeys"] ?: @[];
            [self.padSearchVC.tableView reloadData];
            self.sorting = NO;
            if (self.needSort) {
                self.needSort = self.needSort;
            }
        });
    });
}

#pragma mark - 组织架构机器人入口

- (BOOL)hasOrganizationRobots {
    return [WFCUOrganizationCache sharedCache].orgRobots.count > 0;
}

// 选人界面顶部前导区的行数：创建频道/@所有人 + 机器人入口
- (NSInteger)selectLeadingRowCountForTableView:(UITableView *)tableView {
    if (!self.selectContact || [self isSearchTableView:tableView]) {
        return 0;
    }
    NSInteger count = 0;
    if (self.showCreateChannel || self.showMentionAll) {
        count += 1;
    }
    if ([self hasOrganizationRobots]) {
        count += 1;
    }
    return count;
}

- (void)openRobotList {
    WFCURobotListViewController *vc = [[WFCURobotListViewController alloc] init];
    vc.selectContact = self.selectContact;
    vc.multiSelect = self.multiSelect;
    vc.maxSelectCount = self.maxSelectCount;
    vc.disableUsers = self.disableUsers;
    vc.disableUsersSelected = self.disableUsersSelected;
    if (self.selectContact) {
        if (self.multiSelect) {
            NSMutableSet<NSString *> *robotIds = [[NSMutableSet alloc] init];
            for (WFCURobot *robot in [WFCUOrganizationCache sharedCache].orgRobots) {
                if (robot.robotId.length) {
                    [robotIds addObject:robot.robotId];
                }
            }
            NSMutableArray<NSString *> *initialSelected = [[NSMutableArray alloc] init];
            for (NSString *userId in self.selectedContacts) {
                if ([robotIds containsObject:userId]) {
                    [initialSelected addObject:userId];
                }
            }
            vc.initialSelectedUserIds = initialSelected;
        }
        __weak typeof(self) ws = self;
        vc.selectResult = ^(NSArray<NSString *> *contacts) {
            if (ws.multiSelect) {
                // 机器人列表返回的是机器人最终选中集合：替换原选中联系人中的机器人部分，回到选人页继续选
                NSMutableSet<NSString *> *robotIds = [[NSMutableSet alloc] init];
                for (WFCURobot *robot in [WFCUOrganizationCache sharedCache].orgRobots) {
                    if (robot.robotId.length) {
                        [robotIds addObject:robot.robotId];
                    }
                }
                NSMutableArray<NSString *> *updated = [[NSMutableArray alloc] init];
                for (NSString *userId in ws.selectedContacts) {
                    if (![robotIds containsObject:userId]) {
                        [updated addObject:userId];
                    }
                }
                for (NSString *userId in contacts) {
                    if (![updated containsObject:userId]) {
                        [updated addObject:userId];
                    }
                }
                ws.selectedContacts = updated;
                [ws.tableView reloadData];
                [ws updateRightBarBtn];
            } else {
                if (ws.selectResult) {
                    ws.selectResult(contacts);
                }
                [ws.navigationController popToViewController:ws animated:NO];
                [ws left:nil];
            }
        };
    }
    vc.hidesBottomBarWhenPushed = YES;
    [self.navigationController pushViewController:vc animated:YES];
}

#pragma mark - UITableViewDataSource
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSArray *dataSource;

    if ([self isSearchTableView:tableView] || self.selectContact) {
        NSInteger leadingRows = [self selectLeadingRowCountForTableView:tableView];
        if (leadingRows > 0) {
            if (section == 0) {
                return leadingRows;
            }
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][section-1]];
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][section]];
        }
        return dataSource.count;
    } else {
        if (section == 0) {
            return 3 + [WFCUOrganizationCache sharedCache].rootOrganizationIds.count + [WFCUOrganizationCache sharedCache].bottomOrganizationIds.count + (self.meshEnabled?1:0) + ([self hasOrganizationRobots] ? 1 : 0);
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][section - 1]];
            return dataSource.count;
        }
    }
}

#define REUSEIDENTIFY @"resueCell"
- (WFCUContactTableViewCell *)dequeueOrAllocContactCell:(UITableView *)tableView {
    WFCUContactTableViewCell *contactCell = [tableView dequeueReusableCellWithIdentifier:REUSEIDENTIFY];
    if (contactCell == nil) {
        contactCell = [[WFCUContactTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:REUSEIDENTIFY];
        contactCell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    return contactCell;
}
#define FAVGROUP_REUSEIDENTIFY @"favGroupCell"
- (WFCUContactTableViewCell *)dequeueOrAllocFavGroupCell:(UITableView *)tableView {
    WFCUContactTableViewCell *contactCell = [tableView dequeueReusableCellWithIdentifier:FAVGROUP_REUSEIDENTIFY];
    if (contactCell == nil) {
        contactCell = [[WFCUContactTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:FAVGROUP_REUSEIDENTIFY];
        contactCell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    return contactCell;
}
#define CHANNEL_REUSEIDENTIFY @"channelCell"
- (WFCUContactTableViewCell *)dequeueOrAllocChannelCell:(UITableView *)tableView {
    WFCUContactTableViewCell *contactCell = [tableView dequeueReusableCellWithIdentifier:CHANNEL_REUSEIDENTIFY];
    if (contactCell == nil) {
        contactCell = [[WFCUContactTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:CHANNEL_REUSEIDENTIFY];
        contactCell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    return contactCell;
}
#define NEWFRIEND_REUSEIDENTIFY @"newFriendCell"
- (WFCUNewFriendTableViewCell *)dequeueOrAllocNewFriendCell:(UITableView *)tableView {
    WFCUNewFriendTableViewCell *contactCell = [tableView dequeueReusableCellWithIdentifier:NEWFRIEND_REUSEIDENTIFY];
    if (contactCell == nil) {
        contactCell = [[WFCUNewFriendTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:NEWFRIEND_REUSEIDENTIFY];
        contactCell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    return contactCell;
}
#define SELECT_REUSEIDENTIFY @"resueSelectCell"
- (WFCUContactSelectTableViewCell *)dequeueOrAllocSelectContactCell:(UITableView *)tableView {
    WFCUContactSelectTableViewCell *selectCell = [tableView dequeueReusableCellWithIdentifier:SELECT_REUSEIDENTIFY];
    if (selectCell == nil) {
        selectCell = [[WFCUContactSelectTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:SELECT_REUSEIDENTIFY];
        selectCell.selectionStyle = UITableViewCellSelectionStyleNone;
        selectCell.separatorInset = UIEdgeInsetsMake(0, 102, 0, 0);
    }
    return selectCell;
}
#define ORGANIZATION_REUSEIDENTIFY @"organizationCell"
- (WFCUContactTableViewCell *)dequeueOrAllocOrganizationCell:(UITableView *)tableView {
    WFCUContactTableViewCell *contactCell = [tableView dequeueReusableCellWithIdentifier:ORGANIZATION_REUSEIDENTIFY];
    if (contactCell == nil) {
        contactCell = [[WFCUContactTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:ORGANIZATION_REUSEIDENTIFY];
        contactCell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    return contactCell;
}
// Row display. Implementers should *always* try to reuse cells by setting each cell's reuseIdentifier and querying for available reusable cells with dequeueReusableCellWithIdentifier:
// Cell gets various attributes set automatically based on table (separators) and data source (accessory views, editing controls)

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = nil;
    
    NSArray *dataSource;
    if ([self isSearchTableView:tableView] || self.selectContact) {
        NSInteger leadingRows = [self selectLeadingRowCountForTableView:tableView];
        if (leadingRows > 0) {
            if (indexPath.section == 0) {
                BOOL hasCreateOrMention = self.showCreateChannel || self.showMentionAll;
                NSInteger robotRow = hasCreateOrMention ? 1 : 0;
                if (indexPath.row == robotRow) {
                    WFCUContactTableViewCell *contactCell = [self dequeueOrAllocContactCell:tableView];
                    contactCell.nameLabel.text = WFCString(@"Robot");
                    contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_robot_icon"];
                    contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                    contactCell.onlineView.hidden = YES;
                    return contactCell;
                }
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"new_channel"];
                if (self.showCreateChannel) {
                    cell.textLabel.text = WFCString(@"CreateChannel");
                } else {
                    cell.textLabel.text = WFCString(@"MentionAll");
                }
                cell.textLabel.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:16];
                cell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
                return cell;
            }
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section-1]];
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section]];
        }
    } else {
        if (indexPath.section == 0) {
            if (indexPath.row == 0) {
                WFCUNewFriendTableViewCell *contactCell = [self dequeueOrAllocNewFriendCell:tableView];
                
                contactCell.nameLabel.text = WFCString(@"NewFriend");
                contactCell.portraitView.image = [WFCUImage imageNamed:@"friend_request_icon"];
                [contactCell refresh];
                contactCell.separatorInset = UIEdgeInsetsMake(0, 60, 0, 0);
                
                contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                return contactCell;
            } else if(indexPath.row == 1) {
                WFCUContactTableViewCell *contactCell = [self dequeueOrAllocFavGroupCell:tableView];
                contactCell.separatorInset = UIEdgeInsetsMake(0, 60, 0, 0);
                contactCell.nameLabel.text = WFCString(@"Group");
                contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_group_icon"];
                contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                contactCell.onlineView.hidden = YES;
                return contactCell;
            } else if(indexPath.row == 2) {
                WFCUContactTableViewCell *contactCell = [self dequeueOrAllocChannelCell:tableView];
                
                contactCell.nameLabel.text = WFCString(@"Channel");
                contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_channel_icon"];
                contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                contactCell.onlineView.hidden = YES;
                return contactCell;
            } else if(indexPath.row == 3 && self.meshEnabled) {
                WFCUContactTableViewCell *contactCell = [self dequeueOrAllocChannelCell:tableView];
                
                contactCell.nameLabel.text = WFCString(@"Mesh");
                contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_mesh_icon"];
                contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                contactCell.onlineView.hidden = YES;
                return contactCell;
            } else {
                int index = indexPath.row - 3 - (self.meshEnabled?1:0);
                WFCUContactTableViewCell *contactCell = [self dequeueOrAllocOrganizationCell:tableView];
                if(index < [WFCUOrganizationCache sharedCache].rootOrganizationIds.count) {
                    int orgId = [[WFCUOrganizationCache sharedCache].rootOrganizationIds[index] intValue];
                    WFCUOrganization *organization = [[WFCUOrganizationCache sharedCache] getOrganization:orgId refresh:NO];
                    contactCell.nameLabel.text = organization.name;
                    contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_organization_icon"];
                    contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                    contactCell.onlineView.hidden = YES;
                    return contactCell;
                } else if (index - (int)[WFCUOrganizationCache sharedCache].rootOrganizationIds.count < (int)[WFCUOrganizationCache sharedCache].bottomOrganizationIds.count) {
                    index -= [WFCUOrganizationCache sharedCache].rootOrganizationIds.count;
                    int orgId = [[WFCUOrganizationCache sharedCache].bottomOrganizationIds[index] intValue];
                    WFCUOrganization *organization = [[WFCUOrganizationCache sharedCache] getOrganization:orgId refresh:NO];
                    contactCell.nameLabel.text = organization.name;
                    contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_expended_icon"];
                    contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                    contactCell.onlineView.hidden = YES;
                    return contactCell;
                } else {
                    contactCell.nameLabel.text = WFCString(@"Robot");
                    contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_robot_icon_colored"];
                    contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
                    contactCell.onlineView.hidden = YES;
                    return contactCell;
                }
            }
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section - 1]];
        }
    }

    
    if (self.selectContact) {
        if (self.multiSelect && !self.withoutCheckBox) {
            WFCUContactSelectTableViewCell *selectCell = [self dequeueOrAllocSelectContactCell:tableView];
            WFCCUserInfo *userInfo = dataSource[indexPath.row];
            selectCell.friendUid = userInfo.userId;
            selectCell.multiSelect = self.multiSelect;
            
            if ([self.selectedContacts containsObject:userInfo.userId]) {
                selectCell.checked = YES;
            } else {
                selectCell.checked = NO;
            }
            if ([self.disableUsers containsObject:userInfo.userId]) {
                selectCell.disabled = YES;
              if(self.disableUsersSelected) {
                selectCell.checked = YES;
              } else {
                selectCell.checked = NO;
              }
            } else {
                selectCell.disabled = NO;
            }
            
            cell = selectCell;
        } else {
            WFCUContactTableViewCell *selectCell = [self dequeueOrAllocContactCell:tableView];
            
            WFCCUserInfo *userInfo = dataSource[indexPath.row];
            [selectCell setUserId:userInfo.userId groupId:self.groupId];
            
            selectCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
            cell = selectCell;
        }
    } else {
        if (indexPath.section == 0 && ![self isSearchTableView:tableView]) {
            if (indexPath.row == 0) {
              WFCUNewFriendTableViewCell *contactCell = [self dequeueOrAllocNewFriendCell:tableView];
              [contactCell refresh];

              contactCell.nameLabel.text = WFCString(@"NewFriend");
              contactCell.portraitView.image = [WFCUImage imageNamed:@"friend_request_icon"];
              contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
              cell = contactCell;
            } else {
              WFCUContactTableViewCell *contactCell = [self dequeueOrAllocFavGroupCell:tableView];
              contactCell.nameLabel.text = WFCString(@"Group");
              contactCell.portraitView.image = [WFCUImage imageNamed:@"contact_group_icon"];
              contactCell.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
              cell = contactCell;
            }
        } else {
            WFCUContactTableViewCell *contactCell = [self dequeueOrAllocContactCell:tableView];
            WFCCUserInfo *userInfo = dataSource[indexPath.row];
            [contactCell setUserId:userInfo.userId groupId:self.groupId];
            cell = contactCell;
        }
    }
    if (cell == nil) {
        NSLog(@"error");
    }
    
    return cell;
}

-(NSArray<NSString *> *)sectionIndexTitlesForTableView:(UITableView *)tableView {
    if (@available(iOS 11.0, *)) {
        if (self.selectContact) {
            if ([self selectLeadingRowCountForTableView:tableView] > 0) {
                NSMutableArray *indexs = [[self keysForTableView:tableView] mutableCopy];
                [indexs insertObject:@"" atIndex:0];
                return indexs;
            }
            return [self keysForTableView:tableView];
        }
        if ([self isSearchTableView:tableView]) {
            return [self keysForTableView:tableView];
        }
        NSMutableArray *indexs = [[self keysForTableView:tableView] mutableCopy];
        [indexs insertObject:@"" atIndex:0];
        return indexs;
    } else {
        return nil;
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.selectContact) {
        if ([self selectLeadingRowCountForTableView:tableView] > 0) {
            return [self keysForTableView:tableView].count + 1;
        }
        return [self keysForTableView:tableView].count;
    }
    if ([self isSearchTableView:tableView]) {
        return [self keysForTableView:tableView].count;
    }
    return 1 + [self keysForTableView:tableView].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.selectContact || [self isSearchTableView:tableView]) {
        if ([self selectLeadingRowCountForTableView:tableView] > 0) {
            if (section == 0) {
                return 0;
            }
        }
    } else {
        if(section == 0)
            return 0;
    }
    return 30;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    NSString *title;
    if (self.selectContact || [self isSearchTableView:tableView]) {
        if ([self selectLeadingRowCountForTableView:tableView] > 0) {
            if (section == 0) {
                return nil;
            }
            title = [self keysForTableView:tableView][section-1];
        } else {
            title = [self keysForTableView:tableView][section];
        }
    } else {
        if (section == 0) {
            return nil;
        } else {
            title = [self keysForTableView:tableView][section - 1];
        }
    }
    if (title == nil || title.length == 0) {
        return nil;
    }

    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, 30)];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, self.view.frame.size.width, 30)];
    label.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:13];
    label.textAlignment = NSTextAlignmentLeft;
    if ([title isEqualToString:wfcstar]) {
        title = WFCString(@"StarFriends");
    }
    if([title isEqualToString:aiRobot]) {
        title = WFCString(@"AIAssistant");
    }
    label.text = [NSString stringWithFormat:@"%@", title];
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    // 行高轻微跟随字体变化，避免跳动过大
    CGFloat fontScale = [WFCUConfigManager globalManager].fontScale;
    return 52 + (fontScale - 1.0) * 4;
}

- (UIActivityIndicatorView *)activityIndicator {
    if (!_activityIndicator) {
        _activityIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        _activityIndicator.center = CGPointMake(self.view.bounds.size.width/2, self.view.bounds.size.height/2);
        [self.view addSubview:_activityIndicator];
        [_activityIndicator startAnimating];
        [self.view bringSubviewToFront:_activityIndicator];
    }
    return _activityIndicator;
}

- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index {
  if (self.selectContact) {
    return index;
  }
  if ([self isSearchTableView:tableView]) {
    return index;
  }
  return index;
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    view.backgroundColor = [WFCUConfigManager globalManager].backgroudColor;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray *dataSource;
    if ([self isSearchTableView:tableView] || self.selectContact) {
        NSInteger leadingRows = [self selectLeadingRowCountForTableView:tableView];
        if (leadingRows > 0) {
            if (indexPath.section == 0) {
                BOOL hasCreateOrMention = self.showCreateChannel || self.showMentionAll;
                NSInteger robotRow = hasCreateOrMention ? 1 : 0;
                if (indexPath.row == robotRow) {
                    [self openRobotList];
                } else if (self.showCreateChannel) {
                    [self left:^{
                        if (self.createChannel) {
                            self.createChannel();
                        }
                    }];
                } else {
                    [self left:^{
                        if (self.mentionAll) {
                            self.mentionAll();
                        }
                    }];
                }
                return;
            }
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section-1]];
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section]];
        }
        
    } else {
        if (indexPath.section == 0) {
            if (indexPath.row == 0) {
                UIViewController *addFriendVC = [[WFCUFriendRequestViewController alloc] init];
                addFriendVC.hidesBottomBarWhenPushed = YES;
                [self.navigationController pushViewController:addFriendVC animated:YES];
            } else if(indexPath.row == 1) {
                WFCUFavGroupTableViewController *groupVC = [[WFCUFavGroupTableViewController alloc] init];;
                groupVC.hidesBottomBarWhenPushed = YES;
                [self.navigationController pushViewController:groupVC animated:YES];
            } else if(indexPath.row == 2) {
                WFCUFavChannelTableViewController *channelVC = [[WFCUFavChannelTableViewController alloc] init];;
                channelVC.hidesBottomBarWhenPushed = YES;
                [self.navigationController pushViewController:channelVC animated:YES];
            } else if(indexPath.row == 3 && self.meshEnabled) {
                WFCUDomainTableViewController *channelVC = [[WFCUDomainTableViewController alloc] init];;
                channelVC.hidesBottomBarWhenPushed = YES;
                [self.navigationController pushViewController:channelVC animated:YES];
            } else {
                int index = indexPath.row - 3 - (self.meshEnabled?1:0);
                if(index < [WFCUOrganizationCache sharedCache].rootOrganizationIds.count) {
                    int orgId = [[WFCUOrganizationCache sharedCache].rootOrganizationIds[index] intValue];
                    WFCUOrganizationViewController *orgVC = [[WFCUOrganizationViewController alloc] init];
                    orgVC.organizationIds = @[@(orgId)];
                    orgVC.hidesBottomBarWhenPushed = YES;
                    orgVC.isPushed = YES;
                    [self.navigationController pushViewController:orgVC animated:YES];
                } else if (index - (int)[WFCUOrganizationCache sharedCache].rootOrganizationIds.count < (int)[WFCUOrganizationCache sharedCache].bottomOrganizationIds.count) {
                    index -= [WFCUOrganizationCache sharedCache].rootOrganizationIds.count;
                    int orgId = [[WFCUOrganizationCache sharedCache].bottomOrganizationIds[index] intValue];
                    NSArray<WFCUOrgRelationship *> *rs = [[WFCUOrganizationCache sharedCache] getRelationship:[WFCCNetworkService sharedInstance].userId refresh:NO];
                    __block NSInteger index = orgId;
                    NSMutableArray *ids = [[NSMutableArray alloc] init];
                    while (index) {
                        [ids insertObject:@(index) atIndex:0];
                        __block BOOL has = NO;
                        [rs enumerateObjectsUsingBlock:^(WFCUOrgRelationship * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
                            if(obj.organizationId == index) {
                                index = obj.parentOrganizationId;
                                *stop = YES;
                                has = YES;
                            }
                        }];
                        if(!has) {
                            break;
                        }
                    }
                    WFCUOrganizationViewController *orgVC = [[WFCUOrganizationViewController alloc] init];
                    orgVC.organizationIds = ids;
                    orgVC.hidesBottomBarWhenPushed = YES;
                    orgVC.isPushed = YES;
                    [self.navigationController pushViewController:orgVC animated:YES];
                } else {
                    [self openRobotList];
                }
            }
            return;
        } else {
            dataSource = [self sectionDicForTableView:tableView][[self keysForTableView:tableView][indexPath.section - 1]];
        }
    }
    
    if (self.selectContact) {
        WFCCUserInfo *userInfo = dataSource[indexPath.row];
        if (self.multiSelect) {
            if ([self.disableUsers containsObject:userInfo.userId]) {
                return;
            }
            
            if ([self.selectedContacts containsObject:userInfo.userId]) {
                [self.selectedContacts removeObject:userInfo.userId];
                [tableView reloadData];
            } else {
                if (self.maxSelectCount > 0 && self.selectedContacts.count >= self.maxSelectCount) {
                    [self.view makeToast:WFCString(@"MaxCount")];
                    return;
                }
                
                [self.selectedContacts addObject:userInfo.userId];
                [tableView reloadData];
            }
            [self updateRightBarBtn];
        } else {
            self.selectResult([NSArray arrayWithObjects:userInfo.userId, nil]);
            [self left:nil];
        }
    } else {
        WFCUProfileTableViewController *vc = [[WFCUProfileTableViewController alloc] init];
        WFCCUserInfo *friend = dataSource[indexPath.row];
        vc.userId = friend.userId;

        vc.hidesBottomBarWhenPushed = YES;
        
        [self.navigationController pushViewController:vc animated:YES];
    }
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    if (self.padSearchVC) {
        //双栏下搜索框在右栏那张页面上，只有拖它自己那张结果表才收键盘
        if (scrollView == self.padSearchVC.tableView) {
            [self.padSearchVC.searchBar resignFirstResponder];
        }
        return;
    }
    if (self.searchController.active) {
        [self.searchController.searchBar resignFirstResponder];
    }
}
#pragma mark - UISearchControllerDelegate

- (void)didPresentSearchController:(UISearchController *)searchController {
    self.extendedLayoutIncludesOpaqueBars = YES;
    self.tabBarController.tabBar.hidden = YES;
}

- (void)willDismissSearchController:(UISearchController *)searchController {
    self.tabBarController.tabBar.hidden = NO;
    self.extendedLayoutIncludesOpaqueBars = NO;
}

- (void)didDismissSearchController:(UISearchController *)searchController {
    self.needSort = YES;
}

#pragma mark - 双栏下的搜索：整页开在右栏，输入框长在那张页面上

//点了左栏顶上那条搜索框，与会话列表同一套。对应 android 把 `SearchPortalActivity`
//登记进 `PaneRegistry`、flutter `openSearch` 把搜索路由压进右栏 Navigator 那两条；
//左栏这条框不取焦点（输入框已由 `installSearchTriggerOnSearchBar:` 关掉），
//焦点归右栏那张搜索页自己的输入框。
//每点一次都是一张新页面 —— android：「都不去重：每次进来都该是一张空搜索框」。
- (void)onPadSearchEntryTapped {
    //选人形态（转发、拉群、@某人）本来就没装触发器，这里再兜一道
    if (self.selectContact || !self.tabBarController || ![WFCUPadUtility isSplitLayoutActive]) {
        return;
    }
    WFCUPadSearchResultViewController *searchVC = [[WFCUPadSearchResultViewController alloc] init];
    searchVC.tableView.delegate = self;
    searchVC.tableView.dataSource = self;
    searchVC.searchDelegate = self;
    [self.searchList removeAllObjects];
    self.padSearchSectionDic = nil;
    self.padSearchKeys = @[];
    //先设再送：showDetailViewController: 会同步发出右栏变更通知，
    //通知回来时 padSearchVC 得已经对上号，否则这一页会被当成「别人」而立刻收工。
    self.padSearchVC = searchVC;
    [WFCUPadUtility showDetailViewController:searchVC];
}

//右栏不再是那张搜索页了：用户点开了某个人，或者退回了欢迎页。搜索到此为止。
//放在通知里而不是 didSelectRow: 里，是因为「取消」「返回欢迎页」也得收工。
- (void)onPadDetailChanged:(NSNotification *)notification {
    if (self.padSearchVC && notification.object != self.padSearchVC) {
        [self padSearchDidEnd];
    }
}

- (void)padSearchDidEnd {
    self.padSearchVC = nil;
    self.padSearchSectionDic = nil;
    self.padSearchKeys = nil;
    [self.searchList removeAllObjects];
}

#pragma mark - WFCUPadSearchResultDelegate

- (void)padSearchResultController:(WFCUPadSearchResultViewController *)controller textDidChange:(NSString *)text {
    [self performSearchWithText:text];
}

- (void)padSearchResultControllerDidCancel:(WFCUPadSearchResultViewController *)controller {
    //「取消」就是关掉这张搜索页（android `onCancelClick` -> `finishPage`）。
    //右栏退回欢迎页，padSearchVC 由随之而来的右栏变更通知清掉。
    [WFCUPadUtility resetDetailViewController];
}

#pragma mark - UISearchResultsUpdating

-(void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    if (searchController.active) {
        [self performSearchWithText:[self.searchController.searchBar text]];
    }
}

//按关键字筛好友。单栏下关键字来自左栏那条搜索框，双栏下来自右栏搜索页上那条。
- (void)performSearchWithText:(NSString *)searchString {
    if (self.searchList!= nil) {
        [self.searchList removeAllObjects];
        if(searchString.length) {
            WFCUPinyinUtility *pu = [[WFCUPinyinUtility alloc] init];
            BOOL isChinese = [pu isChinese:searchString];
            for (WFCCUserInfo *friend in self.dataArray) {
                if ([friend.displayName.lowercaseString containsString:searchString.lowercaseString] || [friend.friendAlias.lowercaseString containsString:searchString.lowercaseString]) {
                    [self.searchList addObject:friend];
                } else if(!isChinese) {
                    if([pu isMatch:friend.displayName ofPinYin:searchString] || [pu isMatch:friend.friendAlias ofPinYin:searchString]) {
                        [self.searchList addObject:friend];
                    }
                }
            }
        }
    }
    self.needSort = YES;
}

+ (NSMutableDictionary *)sortedArrayWithPinYinDic:(NSArray *)userList {
    if (!userList)
        return nil;
    NSArray *_keys = @[
                       wfcstar,
                       aiRobot,
                       @"A",
                       @"B",
                       @"C",
                       @"D",
                       @"E",
                       @"F",
                       @"G",
                       @"H",
                       @"I",
                       @"J",
                       @"K",
                       @"L",
                       @"M",
                       @"N",
                       @"O",
                       @"P",
                       @"Q",
                       @"R",
                       @"S",
                       @"T",
                       @"U",
                       @"V",
                       @"W",
                       @"X",
                       @"Y",
                       @"Z",
                       @"#"
                       ];
    
    NSMutableDictionary *infoDic = [NSMutableDictionary new];
    NSMutableArray *_tempOtherArr = [NSMutableArray new];
    BOOL isReturn = NO;
    NSMutableDictionary *firstLetterDict = [[NSMutableDictionary alloc] init];
    
    NSArray<NSString *> *favUsers = [[WFCCIMService sharedWFCIMService] getFavUsers];
    
    NSMutableArray *favArrays = [[NSMutableArray alloc] init];
    for (NSString *favUser in favUsers) {
        for (WFCCUserInfo *userInfo in userList) {
            if ([userInfo.userId isEqualToString:favUser]) {
                [favArrays addObject:userInfo];
                break;
            }
        }
    }
    
    if (favArrays.count) {
        [infoDic setObject:favArrays forKey:wfcstar];
    }
    
    for (WFCCUserInfo *userInfo in userList) {
        if ([userInfo.userId isEqualToString:[WFCUConfigManager globalManager].aiRobotId]) {
            [infoDic setObject:[@[userInfo] mutableCopy] forKey:aiRobot];
            break;
        }
    }
    
    for (NSString *key in _keys) {
        if ([key isEqualToString:wfcstar]) {
            continue;
        }
        if ([key isEqualToString:aiRobot]) {
            continue;
        }
        
        if ([_tempOtherArr count]) {
            isReturn = YES;
        }
        NSMutableArray *tempArr = [NSMutableArray new];
        for (id user in userList) {
            NSString *firstLetter;

            WFCCUserInfo *userInfo = (WFCCUserInfo*)user;
            if([userInfo.userId isEqualToString:[WFCUConfigManager globalManager].aiRobotId]) {
                continue;
            }
            
            NSString *userName = userInfo.displayName;
            if (userInfo.groupAlias.length) {
                userName = userInfo.groupAlias;
            }
            if (userInfo.friendAlias.length) {
                userName = userInfo.friendAlias;
            }
            if (userName.length == 0) {
                userInfo.displayName = [NSString stringWithFormat:@"<%@>", userInfo.userId];
                userName = userInfo.displayName;
            }
            
            firstLetter = [firstLetterDict objectForKey:userName];
            if (!firstLetter) {
                firstLetter = [self getFirstUpperLetter:userName];
                [firstLetterDict setObject:firstLetter forKey:userName];
            }
            
            
            if ([firstLetter isEqualToString:key]) {
                [tempArr addObject:user];
            }
            
            if (isReturn)
                continue;
            char c = [firstLetter characterAtIndex:0];
            if (isalpha(c) == 0) {
                [_tempOtherArr addObject:user];
            }
        }
        if (![tempArr count])
            continue;
        [infoDic setObject:tempArr forKey:key];
    }
    if ([_tempOtherArr count])
        [infoDic setObject:_tempOtherArr forKey:@"#"];
    
    NSArray *keys = [[infoDic allKeys]
                     sortedArrayUsingComparator:^NSComparisonResult(id obj1, id obj2) {
                         
                         return [obj1 compare:obj2 options:NSNumericSearch];
                     }];
    NSMutableArray *allKeys = [[NSMutableArray alloc] initWithArray:keys];
    if ([allKeys containsObject:@"#"]) {
        [allKeys removeObject:@"#"];
        [allKeys insertObject:@"#" atIndex:allKeys.count];
    }
    if ([allKeys containsObject:aiRobot]) {
        [allKeys removeObject:aiRobot];
        [allKeys insertObject:aiRobot atIndex:0];
    }
    if ([allKeys containsObject:wfcstar]) {
        [allKeys removeObject:wfcstar];
        [allKeys insertObject:wfcstar atIndex:0];
    }
    NSMutableDictionary *resultDic = [NSMutableDictionary new];
    [resultDic setObject:infoDic forKey:@"infoDic"];
    [resultDic setObject:allKeys forKey:@"allKeys"];
    [infoDic enumerateKeysAndObjectsUsingBlock:^(id  _Nonnull key, id  _Nonnull obj, BOOL * _Nonnull stop) {
        NSMutableArray *_tempOtherArr = (NSMutableArray *)obj;
        [_tempOtherArr sortUsingComparator:^NSComparisonResult(id  _Nonnull obj1, id  _Nonnull obj2) {
            WFCCUserInfo *user1 = (WFCCUserInfo *)obj1;
            WFCCUserInfo *user2 = (WFCCUserInfo *)obj2;
            NSString *user1Pinyin = [WFCUContactListViewController hanZiToPinYinWithString:user1.displayName];
            NSString *user2Pinyin = [WFCUContactListViewController hanZiToPinYinWithString:user2.displayName];
            return [user1Pinyin compare:user2Pinyin];
        }];
    }];
    return resultDic;
}

+ (NSString *)getFirstUpperLetter:(NSString *)hanzi {
    NSString *pinyin = [self hanZiToPinYinWithString:hanzi];
    NSString *firstUpperLetter = [[pinyin substringToIndex:1] uppercaseString];
    if ([firstUpperLetter compare:@"A"] != NSOrderedAscending &&
        [firstUpperLetter compare:@"Z"] != NSOrderedDescending) {
        return firstUpperLetter;
    } else {
        return @"#";
    }
}

+ (NSString *)hanZiToPinYinWithString:(NSString *)hanZi {
    if (!hanZi) {
        return nil;
    }
    if (!hanziStringDict) {
        hanziStringDict = [[NSMutableDictionary alloc] init];
    }
    
    NSString *pinYinResult = [hanziStringDict objectForKey:hanZi];
    if (pinYinResult) {
        return pinYinResult;
    }
    pinYinResult = [NSString string];
    for (int j = 0; j < hanZi.length; j++) {
        NSString *singlePinyinLetter = nil;
        if ([self isChinese:[hanZi substringWithRange:NSMakeRange(j, 1)]]) {
            singlePinyinLetter = [[NSString
                                   stringWithFormat:@"%c", pinyinFirstLetter([hanZi characterAtIndex:j])]
                                  uppercaseString];
        }else{
            singlePinyinLetter = [hanZi substringWithRange:NSMakeRange(j, 1)];
        }
        
        pinYinResult = [pinYinResult stringByAppendingString:singlePinyinLetter];
    }
    [hanziStringDict setObject:pinYinResult forKey:hanZi];
    return pinYinResult;
}

+ (BOOL)isChinese:(NSString *)text
{
    NSString *match = @"(^[\u4e00-\u9fa5]+$)";
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"SELF matches %@", match];
    return [predicate evaluateWithObject:text];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end

#pragma mark - 组织架构机器人列表页

@interface WFCURobotListViewController () <UITableViewDataSource, UITableViewDelegate>
@property(nonatomic, strong)UITableView *tableView;
@property(nonatomic, strong)NSMutableArray<NSString *> *selectedContacts;
@end

@implementation WFCURobotListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = WFCString(@"Robot");
    self.view.backgroundColor = [WFCUConfigManager globalManager].backgroudColor;

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.backgroundColor = [WFCUConfigManager globalManager].backgroudColor;
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleHeight | UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.tableView];

    if (self.selectContact) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:WFCString(@"Cancel") style:UIBarButtonItemStyleDone target:self action:@selector(onCancelBtn:)];
        if (self.multiSelect) {
            self.selectedContacts = [[NSMutableArray alloc] init];
            NSMutableSet<NSString *> *robotIds = [[NSMutableSet alloc] init];
            for (WFCURobot *robot in [WFCUOrganizationCache sharedCache].orgRobots) {
                if (robot.robotId.length) {
                    [robotIds addObject:robot.robotId];
                }
            }
            for (NSString *userId in self.initialSelectedUserIds) {
                if ([robotIds containsObject:userId] && ![self.selectedContacts containsObject:userId]) {
                    [self.selectedContacts addObject:userId];
                }
            }
            [self updateRightBarBtn];
        }
    }

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onRobotsUpdated:) name:kOrgRobotsUpdated object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (NSArray<WFCURobot *> *)robots {
    return [WFCUOrganizationCache sharedCache].orgRobots ?: @[];
}

- (WFCCUserInfo *)userInfoForRobot:(WFCURobot *)robot {
    WFCCUserInfo *userInfo = [[WFCCUserInfo alloc] init];
    userInfo.userId = robot.robotId;
    userInfo.name = robot.robotName;
    userInfo.displayName = robot.robotName;
    userInfo.portrait = robot.portraitUrl;
    userInfo.type = 1;
    return userInfo;
}

- (void)onRobotsUpdated:(NSNotification *)notification {
    [self.tableView reloadData];
}

- (void)onCancelBtn:(id)sender {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)updateRightBarBtn {
    // 进入列表时可能已有初始选中；允许全部取消后点确定清空机器人选择
    BOOL hasInitialSelection = self.initialSelectedUserIds.count > 0;
    if (self.selectedContacts.count == 0 && !hasInitialSelection) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:WFCString(@"Ok") style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
        self.navigationItem.rightBarButtonItem.enabled = NO;
    } else if (self.maxSelectCount > 1) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:[NSString stringWithFormat:@"%@(%d/%d)", WFCString(@"Ok"), (int)self.selectedContacts.count, self.maxSelectCount] style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
    } else {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:[NSString stringWithFormat:@"%@(%d)", WFCString(@"Ok"), (int)self.selectedContacts.count] style:UIBarButtonItemStyleDone target:self action:@selector(onRightBarBtn:)];
    }
}

- (void)onRightBarBtn:(id)sender {
    [self finishSelection:[self.selectedContacts copy]];
}

- (void)finishSelection:(NSArray<NSString *> *)contacts {
    [self.navigationController popViewControllerAnimated:NO];
    if (self.selectResult) {
        self.selectResult(contacts);
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self robots].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 52;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    WFCURobot *robot = [self robots][indexPath.row];
    WFCCUserInfo *userInfo = [self userInfoForRobot:robot];
    if (self.selectContact) {
        if (self.multiSelect) {
            static NSString *reuse = @"robotSelectCell";
            WFCUContactSelectTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
            if (!cell) {
                cell = [[WFCUContactSelectTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuse];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                cell.separatorInset = UIEdgeInsetsMake(0, 102, 0, 0);
            }
            [cell setUserInfo:userInfo];
            cell.multiSelect = self.multiSelect;
            cell.checked = [self.selectedContacts containsObject:robot.robotId];
            if ([self.disableUsers containsObject:robot.robotId]) {
                cell.disabled = YES;
                cell.checked = self.disableUsersSelected;
            } else {
                cell.disabled = NO;
            }
            return cell;
        }
    }
    static NSString *reuse = @"robotCell";
    WFCUContactTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
    if (!cell) {
        cell = [[WFCUContactTableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuse];
        cell.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
    }
    [cell setUserInfo:userInfo];
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    WFCURobot *robot = [self robots][indexPath.row];
    if (!self.selectContact) {
        WFCUProfileTableViewController *vc = [[WFCUProfileTableViewController alloc] init];
        vc.userId = robot.robotId;
        vc.hidesBottomBarWhenPushed = YES;
        [self.navigationController pushViewController:vc animated:YES];
        return;
    }
    if ([self.disableUsers containsObject:robot.robotId]) {
        return;
    }
    if (self.multiSelect) {
        if ([self.selectedContacts containsObject:robot.robotId]) {
            [self.selectedContacts removeObject:robot.robotId];
        } else {
            if (self.maxSelectCount > 0 && self.selectedContacts.count >= self.maxSelectCount) {
                [self.view makeToast:WFCString(@"MaxCount")];
                return;
            }
            [self.selectedContacts addObject:robot.robotId];
        }
        [tableView reloadData];
        [self updateRightBarBtn];
    } else {
        [self finishSelection:@[robot.robotId]];
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
