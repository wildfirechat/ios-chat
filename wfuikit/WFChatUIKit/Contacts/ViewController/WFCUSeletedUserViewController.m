//
//  SeletedUserViewController.m
//  WFChatUIKit
//
//  Created by Zack Zhang on 2020/4/2.
//  Copyright © 2020 WildFireChat. All rights reserved.
//

#import "WFCUSeletedUserViewController.h"
#import "WFCUSelectedUserCollectionViewCell.h"
#import "WFCUSelectedUserTableViewCell.h"
#import "WFCUUserSectionKeySupport.h"
#import "UIFont+YH.h"
#import "UIColor+YH.h"
#import "UIImage+ERCategory.h"
#import "WFCUConfigManager.h"
#import "WFCUSeletedUserSearchResultViewController.h"
#import "UIView+Toast.h"
#import "WFCUOrganizationCache.h"
#import "WFCUEmployee.h"
#import "WFCUOrganization.h"
#import "WFCUOrgRelationship.h"
#import "WFCUOrganizationEx.h"
#import "WFCUContactListViewController.h"
#import "WFCUConfigManager.h"
#import "WFCUEmployeeEx.h"
#import "MBProgressHUD.h"
#import "WFCUImage.h"

#define SearchBarMinWidth 80
//#import "WFCCIMService.h"
@interface WFCUSeletedUserViewController () <UITableViewDataSource, UITableViewDelegate,
UICollectionViewDataSource, UICollectionViewDelegate,
UISearchBarDelegate, WFCUSelectedUserTableViewCellDelegate>
@property (nonatomic, strong)UITableView *tableView;
@property (nonatomic, strong)UIView *topView;
@property (nonatomic, strong)UICollectionView *selectedUserCollectionView;
@property (nonatomic, strong)UISearchBar *searchBar;

@property (nonatomic, strong)UIButton *doneButton;
@property (nonatomic, strong)NSMutableArray<WFCUSelectModel *> *dataSource;
@property (nonatomic, strong)NSDictionary *sectionDictionary;
@property (nonatomic, strong)NSArray *sectionKeys;
@property(nonatomic, assign)BOOL sorting;
@property(nonatomic, assign)BOOL needSort;
@property (nonatomic, strong)NSMutableArray<WFCUSelectModel *> *selectedUsers;

@property(nonatomic, strong)NSMutableArray<WFCUOrganization *> *organizations;
@property(nonatomic, strong)NSMutableArray<WFCUEmployee *> *employees;

@property(nonatomic, strong)NSMutableArray<WFCUOrganizationEx *> *paths;
@property (nonatomic, strong)NSMutableArray<NSNumber *> *organizationIds;
@end

#define WF_ORG_KEYS @"组织"
#define WF_EMP_KEYS @"员工"
#define WF_ROBOT_KEYS @"机器人"

@implementation WFCUSeletedUserViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.selectedUsers = [[NSMutableArray alloc] init];
    if(!self.disabledUserNotSelected) {
        for (NSString *defaultUserId in self.disableUserIds) {
            WFCUSelectModel *defaultUser = [[WFCUSelectModel alloc] init];
            defaultUser.selectedStatus = Disable_Checked;
            WFCCUserInfo *userInfo = [[WFCCIMService sharedWFCIMService] getUserInfo:defaultUserId inGroup:self.groupId refresh:NO];
            defaultUser.userInfo = userInfo;
            [self.selectedUsers addObject:defaultUser];
        }
    }
    [self loadData];
    [self setUpUI];
}
- (void)updateNavi {
    if(self.organizationIds.count) {
        UIBarButtonItem *back = [[UIBarButtonItem alloc] initWithImage:[WFCUImage imageNamed:@"back"] style:UIBarButtonItemStylePlain target:self action:@selector(onBackBtn:)];
        UIBarButtonItem *close = [[UIBarButtonItem alloc] initWithImage:[WFCUImage imageNamed:@"close"] style:UIBarButtonItemStylePlain target:self action:@selector(cancel)];
        self.navigationItem.leftBarButtonItem = nil;
        self.navigationItem.leftBarButtonItems = @[back, close];
    } else {
        self.navigationItem.leftBarButtonItems = nil;
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:WFCString(@"Cancel") style:UIBarButtonItemStylePlain target:self action:@selector(cancel)];
    }
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self resizeAllView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if ([keyPath isEqualToString:@"contentSize"]) {
        [self resizeAllView];
    }
}

#pragma mark - WFCUSelectedUserTableViewCellDelegate
- (void)didTapNextLevel:(WFCUSelectModel *)model {
    if(model.robotEntry) {
        [self openRobotList];
        return;
    }
    if(!self.organizationIds.count) {
        self.organizationIds = [[NSMutableArray alloc] init];
    }
    if(!self.paths.count) {
        self.paths = [[NSMutableArray alloc] init];
    }
    [self.organizationIds addObject:@(model.organization.organizationId)];
    WFCUOrganizationEx *ex = [[WFCUOrganizationEx alloc] init];
    ex.organizationId = model.organization.organizationId;
    ex.organization = model.organization;
    [self.paths addObject:ex];
    [self loadData];
}

#pragma mark - UISearchBarDelegate
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar {
    WFCUSeletedUserSearchResultViewController *resultVC = [[WFCUSeletedUserSearchResultViewController alloc] init];
    __weak typeof(self)weakSelf = self;
    resultVC.dataSource = self.dataSource;
    resultVC.needSection = self.type == Horizontal;
    resultVC.selectedUsers = self.selectedUsers;
    resultVC.selectedUserBlock = ^(WFCUSelectModel * _Nonnull user) {
        [weakSelf toggelSeletedUser:user];
    };
    if(self.organizationIds.count) {
        resultVC.organizationId = [[self.organizationIds lastObject] integerValue];
    }
    UINavigationController *naviVC = [[UINavigationController alloc] initWithRootViewController:resultVC];
    naviVC.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:naviVC animated:NO completion:nil];
    return NO;
}

#pragma mark - UITableViewDataSource
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    if (self.type == Horizontal) {
        return self.sectionKeys.count;
    } else {
        return 1;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.type == Horizontal) {
        NSString *key = self.sectionKeys[section];
        NSArray *users = self.sectionDictionary[key];
        return users.count;
    } else {
        return self.dataSource.count;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    WFCUSelectedUserTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    cell.delegate = self;
    
    if (self.type == Horizontal) {
        NSString *key = self.sectionKeys[indexPath.section];
        NSArray *models = self.sectionDictionary[key];
        cell.selectedObject = models[indexPath.row];
    } else {
        cell.selectedObject = self.dataSource[indexPath.row];
    }
    
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if (self.type == Vertical) {
        cell.backgroundColor = [UIColor colorWithHexString:@"0x1f2026"];
        cell.separatorInset = UIEdgeInsetsMake(0, 60, 0, 0);
        cell.nameLabel.textColor = [UIColor whiteColor];
        cell.nameLabel.textColor = [UIColor whiteColor];
    } else {
        cell.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);
        cell.backgroundColor = [UIColor whiteColor];
        cell.nameLabel.textColor = [UIColor colorWithHexString:@"0x1d1d1d"];
    }
    [cell updateExternalDomainInfo];
    return cell;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (self.type == Horizontal) {
        NSString *title = self.sectionKeys[section];
        UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, 30)];
        view.backgroundColor = [UIColor colorWithHexString:@"0xededed"];
        UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, self.view.frame.size.width, 30)];
        label.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:13];
        label.textColor = [UIColor colorWithHexString:@"0x828282"];
        label.textAlignment = NSTextAlignmentLeft;
        label.text = [NSString stringWithFormat:@"%@", title];
        [view addSubview:label];
        return view;
        
    } else {
        return nil;
    }
}

- (NSArray<NSString *> *)sectionIndexTitlesForTableView:(UITableView *)tableView {
    if (self.type == Horizontal) {
        return self.sectionKeys;
    } else {
        return nil;
    }
}

#pragma mark - UITableViewDelegate
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 51;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (self.type == Horizontal) {
        return 30;
        
    } else {
        return 0;
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.type == Vertical) {
        WFCUSelectModel *user = nil;
        user = self.dataSource[indexPath.row];
        if (user.robotEntry) {
            [self openRobotList];
            return;
        }
        [self toggelSeletedUser:user];
    } else {
        NSString *key = self.sectionKeys[indexPath.section];
        NSArray *users = self.sectionDictionary[key];
        WFCUSelectModel *user = nil;
        user = users[indexPath.row];
        if (user.robotEntry) {
            [self openRobotList];
            return;
        }
        [self toggelSeletedUser:user];
    }
}

#pragma mark - UICollectionViewDataSource
- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    WFCUSelectedUserCollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"selectedUserC" forIndexPath:indexPath];
    cell.model = self.selectedUsers[indexPath.row];
    cell.isSmall = self.type == Horizontal;
    return cell;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.selectedUsers.count;
}

#pragma mark - UICollectionViewDelegate
- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    [self toggelSeletedUser:self.selectedUsers[indexPath.row]];
}


#pragma mark - private
- (void)resizeAllView {
    CGFloat topSpace = self.navigationController.navigationBar.frame.size.height + [UIApplication sharedApplication].statusBarFrame.size.height;
    if (self.type == Vertical) {
        CGFloat collectionViewHeight = 0;
        CGSize contentSize = self.selectedUserCollectionView.contentSize;
        if (contentSize.height > 52 * 2 + 10) {
            collectionViewHeight = 52 * 2 + 10;
        } else {
            collectionViewHeight = contentSize.height;
        }
        self.selectedUserCollectionView.frame = CGRectMake(16, 0, self.view.frame.size.width - 16 * 2, collectionViewHeight);
        self.searchBar.frame = CGRectMake(16, collectionViewHeight + 12, self.view.frame.size.width - 16 * 2, 38);
        self.topView.frame = CGRectMake(0, topSpace, self.view.frame.size.width, collectionViewHeight + 12 + 26 + 16);
        self.tableView.frame = CGRectMake(0, topSpace + collectionViewHeight + 12 + 26 + 16, self.view.frame.size.width, self.view.frame.size.height - (collectionViewHeight + 12 + 26 + 16 + topSpace));
    } else {
        CGFloat collectionViewWidth = 0;
        CGFloat collectionMaxWidth = self.view.frame.size.width - (16 + SearchBarMinWidth + 8 * 2);
        CGSize contentSize = self.selectedUserCollectionView.contentSize;
        if (contentSize.width > collectionMaxWidth) {
            collectionViewWidth = collectionMaxWidth;
        } else {
            collectionViewWidth = contentSize.width;
        }
        self.selectedUserCollectionView.frame = CGRectMake(16, 6, collectionViewWidth, 40);
        self.searchBar.frame = CGRectMake(16 + collectionViewWidth + 8, 0, self.view.frame.size.width - (16 + collectionViewWidth + 8 * 2), 52);
        self.topView.frame = CGRectMake(0, topSpace, self.view.frame.size.width, 60);
        self.tableView.frame = CGRectMake(0, topSpace + 60, self.view.frame.size.width, self.view.frame.size.height - (60 + topSpace + 2));
    }
}

- (void)loadData {
    self.dataSource = [NSMutableArray new];

    if(self.organizationIds.count) {
        NSInteger orgId = [[self.organizationIds lastObject] integerValue];

        __block MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:self.view animated:YES];
        hud.label.text = WFCString(@"Loading");
        [hud showAnimated:YES];
        
        __weak typeof(self)ws = self;
        [[WFCUOrganizationCache sharedCache] getOrganizationEx:orgId refresh:NO success:^(NSInteger organizationId, WFCUOrganizationEx * _Nonnull ex) {
            [hud hideAnimated:NO];
            if(organizationId == [ws.organizationIds.lastObject integerValue]) {
                WFCUOrganizationEx *p = [ws.paths lastObject];
                p.organization = ex.organization;
                p.subOrganizations = ex.subOrganizations;
                p.employees = ex.employees;
                [ws mergeOrgAndEmps];
            }
        } error:^(int error_code) {
            [hud hideAnimated:NO];
            hud = [MBProgressHUD showHUDAddedTo:ws.view animated:YES];
            hud.mode = MBProgressHUDModeText;
            hud.label.text = WFCString(@"LoadFailed");
            hud.offset = CGPointMake(0.f, MBProgressMaxOffset);
            [hud hideAnimated:YES afterDelay:1.f];
        }];
        [self sortAndRefreshWithList:self.dataSource];
    } else {
        NSArray *userDataSource = nil;
        
        if (self.inputData) {
            userDataSource = self.inputData;
        } else if (self.candidateUsers) {
            userDataSource = [[WFCCIMService sharedWFCIMService] getUserInfos:self.candidateUsers inGroup:nil];
        } else {
            NSArray *userIdList = [[WFCCIMService sharedWFCIMService] getMyFriendList:YES];
            userDataSource = [[WFCCIMService sharedWFCIMService] getUserInfos:userIdList inGroup:nil];
        }
        
        for (WFCCUserInfo *userInfo in userDataSource) {
            __block WFCUSelectModel *info = [[WFCUSelectModel alloc] init];
            info.userInfo = userInfo;
            if ([self.disableUserIds containsObject:info.userInfo.userId]) {
                info.selectedStatus = Disable_Checked;
            }
            [self.selectedUsers enumerateObjectsUsingBlock:^(WFCUSelectModel * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
                if([userInfo.userId isEqualToString:obj.userInfo.userId]) {
                    info = obj;
                    *stop = YES;
                }
            }];
            [self.dataSource addObject:info];
        }
        
        NSMutableArray<NSNumber *> *ids = [[[WFCUOrganizationCache sharedCache] rootOrganizationIds] mutableCopy];
        [ids addObjectsFromArray:[WFCUOrganizationCache sharedCache].bottomOrganizationIds];
        if(ids.count) {
            NSMutableArray *orgs = [[NSMutableArray alloc] init];
            [ids enumerateObjectsUsingBlock:^(NSNumber * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
                WFCUOrganization *org = [[WFCUOrganizationCache sharedCache] getOrganization:[obj integerValue] refresh:NO];
                if(org) {
                    [orgs addObject:org];
                }
            }];
            self.paths = [[NSMutableArray alloc] init];
            WFCUOrganizationEx *ex = [[WFCUOrganizationEx alloc] init];
            ex.subOrganizations = orgs;
            [self.paths addObject:ex];
        }
        [self mergeOrgAndEmps];
        [self sortAndRefreshWithList:self.dataSource];
    }
}

- (void)setUpUI {
    if (self.type != No) {
        [self.view addSubview:self.topView];
        [self.topView addSubview:self.searchBar];
        [self.topView addSubview:self.selectedUserCollectionView];
    }
    [self.view addSubview:self.tableView];
    if (self.type == Vertical) {
        self.view.backgroundColor = [UIColor colorWithHexString:@"0x1f2026"];
        self.tableView.backgroundColor = [UIColor colorWithHexString:@"0x1f2026"];
        self.searchBar.barTintColor = [UIColor colorWithHexString:@"313236"];
        self.selectedUserCollectionView.backgroundColor = [UIColor colorWithHexString:@"0x1f2026"];
        UIImage* searchBarBg = [UIImage imageWithColor:[UIColor colorWithHexString:@"313236"] size:CGSizeMake(self.view.frame.size.width - 8 * 2, 36) cornerRadius:4];
        [self.searchBar setSearchFieldBackgroundImage:searchBarBg forState:UIControlStateNormal];
        self.navigationController.navigationBar.barTintColor = [UIColor colorWithHexString:@"0x1f2026"];
        UINavigationBar *bar = [UINavigationBar appearance];
        bar.barTintColor = [UIColor colorWithHexString:@"0x1f2026"];
        bar.tintColor = [UIColor whiteColor];
        bar.titleTextAttributes = @{NSForegroundColorAttributeName : [UIColor whiteColor]};
        bar.barStyle = UIBarStyleDefault;
        
        if (@available(iOS 13, *)) {
            UINavigationBarAppearance *navBarAppearance = [[UINavigationBarAppearance alloc] init];
            bar.standardAppearance = navBarAppearance;
            bar.scrollEdgeAppearance = navBarAppearance;
            navBarAppearance.backgroundColor = [UIColor colorWithHexString:@"0x1f2026"];
            navBarAppearance.titleTextAttributes = @{NSForegroundColorAttributeName:[UIColor whiteColor]};
        }
        self.title = WFCString(@"ChooseMember");
        
        self.doneButton = [UIButton buttonWithType:UIButtonTypeCustom];
        self.doneButton.frame = CGRectMake(0, 0, 52, 30);
        [self setDoneButtonStyleAndContent:NO];
        [self.doneButton setTitle:WFCString(@"Done") forState:UIControlStateNormal];
        self.doneButton.titleLabel.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:15];
        //这一支把导航条临时改成了 0x1f2026、tintColor 白色，白字是对的，显式写出来即可。
        //（UIButtonTypeCustom 的标题色默认就是白色，但 setTintColor: 根本管不到自定义按钮的标题，
        //  靠默认值是碰巧对上的。）
        [self.doneButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        self.doneButton.layer.cornerRadius = 4;
        self.doneButton.layer.masksToBounds = YES;
        self.doneButton.enabled = NO;
        [self.doneButton addTarget:self action:@selector(finish) forControlEvents:UIControlEventTouchUpInside];
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.doneButton];
        
    } else {
        self.view.backgroundColor = [UIColor whiteColor];
        self.tableView.backgroundColor = [UIColor whiteColor];
        self.selectedUserCollectionView.backgroundColor = [UIColor whiteColor];
        self.searchBar.barTintColor = [UIColor whiteColor];
        UIImage* searchBarBg = [UIImage imageWithColor:[UIColor whiteColor] size:CGSizeMake(self.view.frame.size.width - 8 * 2, 36) cornerRadius:4];
        [self.searchBar setSearchFieldBackgroundImage:searchBarBg forState:UIControlStateNormal];
        self.title = WFCString(@"StartConversion");
        self.doneButton = [UIButton buttonWithType:UIButtonTypeCustom];
        self.doneButton.frame = CGRectMake(0, 0, 52, 30);
        [self setDoneButtonStyleAndContent:NO];
        [self.doneButton setTitle:WFCString(@"Done") forState:UIControlStateNormal];
        self.doneButton.titleLabel.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:15];
        //这一支用的是全局导航条外观。原先没设标题色，靠的是 UIButtonTypeCustom 的默认白色
        //（setTintColor: 管不到自定义按钮的标题），白字落在浅色导航条上就完全看不见。
        //改成与左边那颗「取消」同一个颜色 —— 系统画 bar button 用的就是 bar.tintColor，
        //而 setupNavBar 把它设成了 naviTextColor，两颗按钮从此一致，换主题、深色模式也跟着走。
        [self.doneButton setTitleColor:[WFCUConfigManager globalManager].naviTextColor forState:UIControlStateNormal];
        self.doneButton.layer.cornerRadius = 4;
        self.doneButton.layer.masksToBounds = YES;
        self.doneButton.enabled = NO;
        [self.doneButton addTarget:self action:@selector(finish) forControlEvents:UIControlEventTouchUpInside];
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.doneButton];
    }
}

- (void)setDoneButtonStyleAndContent:(BOOL)enable {
    if (enable) {
        self.doneButton.enabled = YES;
        self.doneButton.alpha = 1.0;

        if (self.type == Horizontal) {
            [self.doneButton setTitle:[NSString stringWithFormat:WFCString(@"DoneCount"), (unsigned long)self.selectedUsers.count] forState:UIControlStateNormal];
            [self.doneButton sizeToFit];
            self.doneButton.frame = CGRectMake(0, 0, self.doneButton.frame.size.width + 8 * 2, self.doneButton.frame.size.height);
        } else {
            [self.doneButton setTitle:[NSString stringWithFormat:WFCString(@"DoneCountWithMax"), (unsigned long)self.selectedUsers.count, self.maxSelectCount] forState:UIControlStateNormal];
            [self.doneButton sizeToFit];
            self.doneButton.frame = CGRectMake(0, 0, self.doneButton.frame.size.width + 8 * 2, self.doneButton.frame.size.height);
        }

    } else {
        self.doneButton.enabled = NO;
        self.doneButton.alpha = 0.6;
        self.doneButton.frame = CGRectMake(0, 0, 52, 30);
        [self.doneButton setTitle:WFCString(@"Done") forState:UIControlStateNormal];
    }
}

- (void)cancel {
    [_selectedUserCollectionView removeObserver:self forKeyPath:@"contentSize"];
    [[WFCUConfigManager globalManager] setupNavBar];
    //iPad 双栏下这一页是压进右栏的（发起聊天等入口），没有模态可关，只能退回下面那一层。
    //presentingViewController 在模态里的子页面上也是非空的，据此区分两种形态即可。
    if (!self.presentingViewController && self.navigationController.viewControllers.count > 1) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}

- (void)onBackBtn:(UIBarButtonItem *)sender {
    if(self.organizationIds.count) {
        [self.organizationIds removeLastObject];
        [self.paths removeLastObject];
        [self loadData];
    } else {
        [self cancel];
    }
}

- (void)finish {
    [_selectedUserCollectionView removeObserver:self forKeyPath:@"contentSize"];

    [[WFCUConfigManager globalManager] setupNavBar];
    NSMutableArray *selectedUserIds = [NSMutableArray new];
    NSMutableArray<NSNumber *> *orgIds = [[NSMutableArray alloc] init];
    for (WFCUSelectModel *user in self.selectedUsers) {
        if (user.selectedStatus == Checked) {
            if(user.userInfo) {
                [selectedUserIds addObject:user.userInfo.userId];
            } else if(user.employee) {
                [selectedUserIds addObject:user.employee.employeeId];
            } else if(user.organization) {
                [orgIds addObject:@(user.organization.organizationId)];
            }
        }
    }
    
    if(orgIds.count) {
        __weak typeof(self) ws = self;
        __block MBProgressHUD *hud = [MBProgressHUD showHUDAddedTo:self.view animated:YES];
        hud.label.text = WFCString(@"Loading");
        [hud showAnimated:YES];
        
        [[WFCUConfigManager globalManager].orgServiceProvider getBatchOrgEmployees:orgIds success:^(NSArray<NSString *> * _Nonnull employeeIds) {
            [hud hideAnimated:NO];
            [selectedUserIds removeObjectsInArray:employeeIds];
            [selectedUserIds addObjectsFromArray:employeeIds];
            ws.selectResult(selectedUserIds);
            [ws dismissViewControllerAnimated:NO completion:nil];
        } error:^(int error_code) {
            [hud hideAnimated:NO];
            hud = [MBProgressHUD showHUDAddedTo:ws.view animated:YES];
            hud.mode = MBProgressHUDModeText;
            hud.label.text = WFCString(@"LoadFailed");
            hud.offset = CGPointMake(0.f, MBProgressMaxOffset);
            [hud hideAnimated:YES afterDelay:1.f];
        }];
    } else {
        self.selectResult(selectedUserIds);
        [self dismissViewControllerAnimated:NO completion:nil];
    }
}

- (WFCURobot *)robotFromCache:(NSString *)robotId {
    for (WFCURobot *robot in [WFCUOrganizationCache sharedCache].orgRobots) {
        if ([robot.robotId isEqualToString:robotId]) {
            return robot;
        }
    }
    return nil;
}

- (NSSet<NSString *> *)robotIdSet {
    NSMutableSet<NSString *> *ids = [[NSMutableSet alloc] init];
    for (WFCURobot *robot in [WFCUOrganizationCache sharedCache].orgRobots) {
        if (robot.robotId.length) {
            [ids addObject:robot.robotId];
        }
    }
    return ids;
}

- (NSArray<NSString *> *)selectedRobotIds {
    NSSet<NSString *> *robotIds = [self robotIdSet];
    NSMutableArray<NSString *> *selected = [[NSMutableArray alloc] init];
    for (WFCUSelectModel *model in self.selectedUsers) {
        NSString *userId = model.userInfo.userId;
        if (userId.length && [robotIds containsObject:userId] && ![selected containsObject:userId]) {
            [selected addObject:userId];
        }
    }
    return selected;
}

- (SelectedStatusType)robotEntryStatus {
    NSInteger total = [WFCUOrganizationCache sharedCache].orgRobots.count;
    NSInteger selected = [self selectedRobotIds].count;
    if (selected <= 0) {
        return Unchecked;
    }
    if (selected >= total) {
        return Checked;
    }
    return Partially_Checked;
}

- (void)updateRobotEntryStatus {
    WFCUSelectModel *entry = [[self.sectionDictionary objectForKey:WF_ROBOT_KEYS] firstObject];
    if (entry) {
        entry.selectedStatus = [self robotEntryStatus];
        [self.tableView reloadData];
    }
}

- (void)openRobotList {
    WFCURobotListViewController *vc = [[WFCURobotListViewController alloc] init];
    vc.selectContact = YES;
    vc.multiSelect = YES;
    vc.maxSelectCount = self.maxSelectCount;
    vc.disableUsers = self.disableUserIds;
    vc.disableUsersSelected = self.disabledUserNotSelected;
    vc.initialSelectedUserIds = [self selectedRobotIds];
    __weak typeof(self) ws = self;
    vc.selectResult = ^(NSArray<NSString *> *contacts) {
        [ws updateRobotSelection:contacts];
    };
    [self.navigationController pushViewController:vc animated:YES];
}

- (void)updateRobotSelection:(NSArray<NSString *> *)contacts {
    NSSet<NSString *> *robotIds = [self robotIdSet];
    NSSet<NSString *> *newSelected = [NSSet setWithArray:contacts ?: @[]];

    // 1) 机器人列表里被取消勾选的机器人，从已选人员中移除
    NSMutableIndexSet *removeIndexes = [[NSMutableIndexSet alloc] init];
    [self.selectedUsers enumerateObjectsUsingBlock:^(WFCUSelectModel * _Nonnull model, NSUInteger idx, BOOL * _Nonnull stop) {
        NSString *userId = model.userInfo.userId;
        if (userId.length && [robotIds containsObject:userId] && ![newSelected containsObject:userId]) {
            [removeIndexes addIndex:idx];
        }
    }];
    [self.selectedUsers removeObjectsAtIndexes:removeIndexes];

    // 2) 新增勾选的机器人
    for (NSString *robotId in contacts) {
        BOOL exists = NO;
        for (WFCUSelectModel *selected in self.selectedUsers) {
            if ([selected.userInfo.userId isEqualToString:robotId]) {
                exists = YES;
                break;
            }
        }
        if (exists) {
            continue;
        }
        if (self.maxSelectCount > 0 && self.selectedUsers.count >= self.maxSelectCount) {
            [self.view makeToast:WFCString(@"MaxCount")];
            break;
        }
        WFCCUserInfo *userInfo = [[WFCCIMService sharedWFCIMService] getUserInfo:robotId inGroup:self.groupId refresh:NO];
        if (!userInfo.userId.length) {
            WFCURobot *robot = [self robotFromCache:robotId];
            WFCCUserInfo *info = [[WFCCUserInfo alloc] init];
            info.userId = robotId;
            info.name = robot.robotName ?: robotId;
            info.displayName = robot.robotName ?: robotId;
            info.portrait = robot.portraitUrl;
            info.type = 1;
            userInfo = info;
        }
        WFCUSelectModel *model = [[WFCUSelectModel alloc] init];
        model.userInfo = userInfo;
        model.selectedStatus = Checked;
        [self.selectedUsers addObject:model];
    }

    [self.selectedUserCollectionView reloadData];
    [self updateRobotEntryStatus];
    [self setDoneButtonStyleAndContent:self.selectedUsers.count > 0];
}

- (void)mergeOrgAndEmps {
    NSMutableDictionary *dict = [self.sectionDictionary mutableCopy];
    NSMutableArray *array = [self.sectionKeys mutableCopy];
    [dict removeObjectForKey:WF_ORG_KEYS];
    [dict removeObjectForKey:WF_EMP_KEYS];
    [dict removeObjectForKey:WF_ROBOT_KEYS];
    [array removeObject:WF_ORG_KEYS];
    [array removeObject:WF_EMP_KEYS];
    [array removeObject:WF_ROBOT_KEYS];
    WFCUOrganizationEx *ex = [self.paths lastObject];
    if(ex.employees.count) {
        NSMutableArray *emps = [[NSMutableArray alloc] init];
        [ex.employees enumerateObjectsUsingBlock:^(WFCUEmployee * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
            WFCUSelectModel *model = [[WFCUSelectModel alloc] init];
            model.employee = obj;
            model.selectedStatus = Unchecked;
            [self.selectedUsers enumerateObjectsUsingBlock:^(WFCUSelectModel * _Nonnull obj1, NSUInteger idx, BOOL * _Nonnull stop) {
                if([obj1.employee.employeeId isEqualToString:model.employee.employeeId]) {
                    model.selectedStatus = obj1.selectedStatus;
                    *stop = YES;
                }
            }];
            [emps addObject:model];
        }];
        
        dict[WF_EMP_KEYS] = emps;
        [array insertObject:WF_EMP_KEYS atIndex:0];
    }
    NSMutableArray *orgs = [[NSMutableArray alloc] init];
    if(ex.subOrganizations.count) {
        [ex.subOrganizations enumerateObjectsUsingBlock:^(WFCUOrganization * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
            WFCUSelectModel *model = [[WFCUSelectModel alloc] init];
            model.organization = obj;
            model.selectedStatus = Unchecked;
            [self.selectedUsers enumerateObjectsUsingBlock:^(WFCUSelectModel * _Nonnull obj1, NSUInteger idx, BOOL * _Nonnull stop) {
                if(obj1.organization.organizationId == model.organization.organizationId) {
                    model.selectedStatus = obj1.selectedStatus;
                    *stop = YES;
                }
            }];
            
            [orgs addObject:model];
        }];
    }
    if(orgs.count) {
        dict[WF_ORG_KEYS] = orgs;
        [array insertObject:WF_ORG_KEYS atIndex:0];
    }
    // 机器人与组织架构在 UI 上完全独立：
    // 只在选人根层级显示单独的「机器人」分组；进入组织内部后不再出现机器人
    BOOL atOrganizationRoot = self.organizationIds.count == 0;
    if (atOrganizationRoot && [WFCUOrganizationCache sharedCache].orgRobots.count > 0) {
        WFCUOrganization *robotOrg = [[WFCUOrganization alloc] init];
        robotOrg.organizationId = 0;
        robotOrg.name = WFCString(@"Robot");
        WFCUSelectModel *robotModel = [[WFCUSelectModel alloc] init];
        robotModel.organization = robotOrg;
        robotModel.robotEntry = YES;
        robotModel.selectedStatus = [self robotEntryStatus];
        dict[WF_ROBOT_KEYS] = @[robotModel];
        NSInteger robotIndex = [array containsObject:WF_ORG_KEYS] ? 1 : 0;
        [array insertObject:WF_ROBOT_KEYS atIndex:robotIndex];
    }
    self.sectionDictionary = dict;
    self.sectionKeys = array;
    [self.tableView reloadData];
    [self updateNavi];
}

- (void)sortAndRefreshWithList:(NSArray *)friendList {
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSMutableDictionary *resultDic = [WFCUUserSectionKeySupport userSectionKeys:friendList];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.sectionDictionary = resultDic[@"infoDic"];
            self.sectionKeys = resultDic[@"allKeys"];
            [self mergeOrgAndEmps];
        });
    });
}

- (BOOL)toggelSeletedUser:(WFCUSelectModel *)user {
    if (user.selectedStatus == Disable_Checked) {
        return NO;
    } else if (user.selectedStatus == Checked) {
        user.selectedStatus = Unchecked;
        NSIndexPath *removeIndexPath = [NSIndexPath indexPathForItem:[self.selectedUsers indexOfObject:user] inSection:0];
        [self.selectedUsers removeObject:user];
        [self.selectedUserCollectionView deleteItemsAtIndexPaths:@[removeIndexPath]];
    } else if (user.selectedStatus == Unchecked) {
        if (self.maxSelectCount > 0 && self.selectedUsers.count >= self.maxSelectCount) {
            [self.view makeToast:WFCString(@"MaxCount")];
            return NO;
        }
        user.selectedStatus = Checked;
        [self.selectedUsers addObject:user];
        NSIndexPath *insertIndexPath = [NSIndexPath indexPathForItem:self.selectedUsers.count - 1 inSection:0];
        [self.selectedUserCollectionView insertItemsAtIndexPaths:@[insertIndexPath]];
        __weak typeof(self)weakSelf = self;

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if(insertIndexPath.row < self.selectedUsers.count) {
                if (weakSelf.type == Vertical) {
                    [weakSelf.selectedUserCollectionView scrollToItemAtIndexPath:insertIndexPath atScrollPosition:UICollectionViewScrollPositionTop animated:YES];
                } else {
                    [weakSelf.selectedUserCollectionView scrollToItemAtIndexPath:insertIndexPath atScrollPosition:UICollectionViewScrollPositionLeft animated:YES];
                }
            }
        });
    }
    [self setDoneButtonStyleAndContent:self.selectedUsers.count > 0];

    if (self.type == Vertical) {
        NSIndexPath *indexPath = [NSIndexPath indexPathForRow:[self.dataSource indexOfObject:user] inSection:0];
        [self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    } else {
        [self reloadCellForUser:user];
    }
    
    
    return YES;
    
}

- (void)reloadCellForUser:(WFCUSelectModel *)user {
    for (NSString *key in self.sectionKeys) {
        NSArray *users = self.sectionDictionary[key];
        for (WFCUSelectModel *u in users) {
            if ([u isEqual:user]) {
                NSInteger section = [self.sectionKeys indexOfObject:key];
                NSInteger row =  [users indexOfObject:u];
                NSIndexPath *indexPath = [NSIndexPath indexPathForRow:row inSection:section];
                [self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
            }
        }
    }
}

#pragma mark - getter
- (UICollectionView *)selectedUserCollectionView {
    if (!_selectedUserCollectionView) {
        UICollectionViewFlowLayout *flowLayout = [[UICollectionViewFlowLayout alloc] init];
        
        CGRect rect = CGRectZero;
        if (self.type == Vertical) {
            flowLayout.itemSize = CGSizeMake(52, 52);
            flowLayout.scrollDirection = UICollectionViewScrollDirectionVertical;
            rect = CGRectMake(16, 0, self.view.frame.size.width - 16 * 2, 1);
        } else {
            flowLayout.itemSize = CGSizeMake(40, 40);
            flowLayout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
            rect = CGRectMake(16, 6, 1, 24);
            
        }
        
        _selectedUserCollectionView = [[UICollectionView alloc] initWithFrame:rect collectionViewLayout:flowLayout];
        _selectedUserCollectionView.delegate = self;
        _selectedUserCollectionView.dataSource = self;
        [_selectedUserCollectionView registerClass:[WFCUSelectedUserCollectionViewCell class] forCellWithReuseIdentifier:@"selectedUserC"];
        [_selectedUserCollectionView addObserver:self forKeyPath:@"contentSize" options:NSKeyValueObservingOptionNew context:nil];
    }
    return _selectedUserCollectionView;
}

- (UITableView *)tableView {
    if (!_tableView) {
        _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
        _tableView.delegate = self;
        _tableView.dataSource = self;
        if (@available(iOS 15, *)) {
            _tableView.sectionHeaderTopPadding = 0;
        }
        _tableView.sectionIndexColor = [UIColor colorWithHexString:@"0x4e4e4e"];
        _tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
        
        [_tableView registerClass:[WFCUSelectedUserTableViewCell class] forCellReuseIdentifier:@"cell"];
        
    }
    return _tableView;
}

- (UIView *)topView {
    if (!_topView) {
        _topView = [UIView new];
        if (self.type == Horizontal) {
            _topView.backgroundColor = [WFCUConfigManager globalManager].naviBackgroudColor;
            UIView *insertView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, 52)];
            insertView.backgroundColor = [UIColor whiteColor];
            [_topView addSubview:insertView];
        }
    }
    return _topView;
}

- (UISearchBar *)searchBar {
    if (!_searchBar) {
        _searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
        _searchBar.delegate = self;
        _searchBar.placeholder = WFCString(@"Search");
        _searchBar.barStyle = UIBarStyleDefault;
    }
    return _searchBar;
}
@end
